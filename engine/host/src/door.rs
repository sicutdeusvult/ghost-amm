// V54B: the service's front door. Whoever can reach it asks the service over HTTP: one question a connection, a JSON
// object in, a JSON object out. The door holds no state and decides nothing. It reads the question, hands it to the
// one thread that owns the service, and writes the answer back. It knows nobody: there is no log-in here, and no
// limit on how often one caller asks. Whoever runs the service puts the door where only the platform's own server
// reaches it.
use std::collections::VecDeque;
use std::io::{BufRead,BufReader,Read,Write};
use std::net::{Shutdown,TcpListener,TcpStream};
use std::sync::atomic::{AtomicUsize,Ordering};
use std::sync::mpsc::{channel,Receiver,RecvTimeoutError,Sender as Teller};
use std::sync::Arc;

/// One question at the door: which door, what was asked, and where the answer goes.
struct Asked{door:String,body:Value,tell:Teller<Value>}
/// The doors there are, and how each is knocked at.
const DOORS:[(&str,&str);7]=[("GET","/status"),("POST","/quote"),("POST","/market"),("POST","/register"),("POST","/claim"),("POST","/opening"),("POST","/work")];
/// The most a question's head and its body may weigh, the most questions that may be inside at once, and the most
/// that is still read from a caller who has his answer.
const HEAD_MOST:usize=8*1024;
const BODY_MOST:usize=16*1024;
const INSIDE_MOST:usize=64;
const LEFT_MOST:usize=64*1024;
/// An answer that is one word.
fn word(said:&str)->Value{json!({"said":said})}
/// An answer as it goes over the line: head and body in one piece.
fn spoken(status:u16,answer:&Value)->Vec<u8>{
    let text=answer.to_string();let reason=match status{200=>"OK",400=>"Bad Request",404=>"Not Found",413=>"Payload Too Large",431=>"Request Header Fields Too Large",_=>"Service Unavailable"};
    format!("HTTP/1.1 {status} {reason}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{text}",text.len()).into_bytes()
}
/// One HTTP request off a connection: its method, its path and its body. Err is the status to answer with.
fn question(r:&mut BufReader<TcpStream>)->Result<(String,String,Vec<u8>),u16>{
    let (mut first,mut length,mut read,mut pieces)=(None,0usize,0usize,false);
    loop{
        let mut line=String::new();
        let n=r.by_ref().take((HEAD_MOST-read) as u64+1).read_line(&mut line).map_err(|_|400u16)?;
        if n==0{return Err(400)}
        read+=n;if read>HEAD_MOST{return Err(431)}
        let l=line.trim_end_matches(['\r','\n']);
        if first.is_none(){
            let mut p=l.split(' ');let (method,path,version)=(p.next().unwrap_or(""),p.next().unwrap_or(""),p.next().unwrap_or(""));
            if !version.starts_with("HTTP/1.")||p.next().is_some(){return Err(400)}
            first=Some((method.to_string(),path.to_string()));continue
        }
        if l.is_empty(){break}
        let (name,value)=l.split_once(':').ok_or(400u16)?;
        if name.eq_ignore_ascii_case("content-length"){length=value.trim().parse().map_err(|_|400u16)?;}
        if name.eq_ignore_ascii_case("transfer-encoding"){pieces=true;}
    }
    // A body that comes in pieces is not read: a question is small and says how long it is. One that says it is too
    // long is not read either.
    if pieces{return Err(400)}
    if length>BODY_MOST{return Err(413)}
    let mut body=vec![0;length];r.read_exact(&mut body).map_err(|_|400u16)?;
    let (method,path)=first.ok_or(400u16)?;Ok((method,path,body))
}
/// One connection: one question, one answer. A question that is none is answered here; one that is one waits for
/// the service's own thread, however long a turn takes.
fn inside(stream:TcpStream,queue:&Teller<Asked>){
    let _=stream.set_read_timeout(Some(Duration::from_secs(10)));let _=stream.set_write_timeout(Some(Duration::from_secs(10)));let _=stream.set_nodelay(true);
    let Ok(mut out)=stream.try_clone() else{return};let mut r=BufReader::new(stream);
    let (status,answer)=match question(&mut r){
        Err(status)=>(status,word("NOT-A-QUESTION")),
        Ok((method,path,_)) if !DOORS.contains(&(method.as_str(),path.as_str()))=>(404,word("NO-SUCH-DOOR")),
        Ok((_,path,body))=>{
            let asked:Option<Value>=if body.is_empty(){Some(json!({}))}else{serde_json::from_slice(&body).ok().filter(|v:&Value|v.is_object())};
            match asked{
                None=>(400,word("NOT-A-QUESTION")),
                Some(body)=>{let (tell,told)=channel();
                    if queue.send(Asked{door:path,body,tell}).is_err(){(503,word("NOT-NOW"))}else{match told.recv(){Ok(a)=>(200,a),Err(_)=>(503,word("NOT-NOW"))}}}
            }
        }
    };
    let _=out.write_all(&spoken(status,&answer));
    // The caller may have sent more than was read. A connection that is closed with something unread in it is cut,
    // and the answer can be lost on its way. So the door says that it has no more to say, and reads what still
    // comes, for a second and a little at most, before it lets go.
    let _=out.shutdown(Shutdown::Write);let _=out.set_read_timeout(Some(Duration::from_secs(1)));
    let mut rest=[0u8;4096];let mut left=0usize;
    while left<LEFT_MOST{match r.read(&mut rest){Ok(0)|Err(_)=>break,Ok(n)=>left+=n}}
}
/// Opens the door at `at`, an address and a port (port 0: any free one). Returns where it listens, and the queue of
/// what is asked: the service's own thread takes the questions from there, one at a time.
fn open_door(at:&str)->(String,Receiver<Asked>){
    let listener=TcpListener::bind(at).unwrap_or_else(|e|panic!("the door cannot listen at {at}: {e}"));let here=listener.local_addr().expect("an address").to_string();
    let (queue,asked)=channel();let count=Arc::new(AtomicUsize::new(0));
    std::thread::spawn(move||{
        // Callers who were told to come back: nobody reads what they sent. Each connection is kept for a second, so
        // that its answer is not lost on the way, and let go when the next caller comes. There are never more of
        // them than may be inside.
        let mut leaving:VecDeque<(Instant,TcpStream)>=VecDeque::new();
        for stream in listener.incoming(){
            while leaving.len()>=INSIDE_MOST||leaving.front().is_some_and(|(since,_)|since.elapsed()>=Duration::from_secs(1)){leaving.pop_front();}
            let Ok(mut stream)=stream else{continue};
            if count.fetch_add(1,Ordering::SeqCst)>=INSIDE_MOST{
                count.fetch_sub(1,Ordering::SeqCst);
                let _=stream.write_all(&spoken(503,&word("NOT-NOW")));let _=stream.shutdown(Shutdown::Write);leaving.push_back((Instant::now(),stream));continue
            }
            let (queue,count)=(queue.clone(),count.clone());
            std::thread::spawn(move||{inside(stream,&queue);count.fetch_sub(1,Ordering::SeqCst);});
        }
    });
    (here,asked)
}
