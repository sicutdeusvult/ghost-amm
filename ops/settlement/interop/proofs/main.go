// Offline compatibility test. Only the pinned SPR keys and synthetic test
// witnesses are accepted. No setup, ledger, signer, HTTP or worker entry point.
package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"runtime/debug"

	"github.com/consensys/gnark-crypto/ecc"
	"github.com/consensys/gnark/backend/groth16"
	"github.com/consensys/gnark/backend/witness"
	_ "github.com/helius-labs/zolana/prover/server/circuits/spp_transaction/custom" // Use upstream hint registration for the serialized SPR systems.
	"github.com/helius-labs/zolana/prover/server/prover/common"
)

type artifact struct {
	name                string
	header              [3]uint32
	key, input, control string
}

var pinned = []artifact{
	{"transfer_eddsa_ring_1_2.key", [3]uint32{1, 2, 1},
		"be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016",
		"fa5653cfc1cf672015d71c0f4b542858fd6bc3367d41ac15b910f6f44d90c70e",
		"8370f79c99a659820575927e2e5da3766ddfe2ae548c5c6492df385d137eaf03"},
	{"transfer_ring_1_2.key", [3]uint32{1, 2, 0},
		"22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe",
		"4f8832bd185fc89c7441b3a09f64017877654fb738cb0a2125d321433d7b8b2b",
		"876f321d1b2de87811942ce42dd12029521cabcdfe5692758ead48de25af7714"},
	{"transfer_ring_2_4.key", [3]uint32{2, 4, 0},
		"4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21",
		"c252efc346099f93ec94688e09e26c34039df1a2ecd3eb634163a2db36db8b2c",
		"144bb734b3f5bc26c22a290dd98c9a9dc56926d5535dde09f58122223b478ba7"},
	{"transfer_ring_3_4.key", [3]uint32{3, 4, 0},
		"f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd",
		"d363361e73683d4ae03056c8c7a158df845ac1b68a07ce32ac636b16a8707d0b",
		"634954cb0454039a87d6b27faccc8b2259a736f4d53eed8e303f79067f216c87"},
}

func require(ok bool, label string) {
	if !ok {
		fmt.Fprintln(os.Stderr, "Stopped:", label)
		os.Exit(1)
	}
}
func version(info *debug.BuildInfo, name string) string {
	for _, d := range info.Deps {
		if d.Path == name && d.Replace == nil {
			return d.Version
		}
	}
	return ""
}
func read(path string, limit int64, pin string) *bytes.Reader {
	st, err := os.Lstat(path)
	require(err == nil && st.Mode().IsRegular() && st.Size() > 0 && st.Size() <= limit, "file metadata")
	f, err := os.Open(path)
	require(err == nil, "open")
	defer f.Close()
	raw, err := io.ReadAll(io.LimitReader(f, limit+1))
	require(err == nil && int64(len(raw)) == st.Size(), "read")
	if pin != "" {
		require(fmt.Sprintf("%x", sha256.Sum256(raw)) == pin, "unexpected synthetic input or key")
	}
	return bytes.NewReader(raw)
}
func loadInput(dir string, a artifact, i int, pin string) witness.Witness {
	r := read(filepath.Join(dir, fmt.Sprintf("%s.%d.witness", a.name, i)), 65536, pin)
	w, err := witness.New(ecc.BN254.ScalarField())
	require(err == nil, "witness creation")
	_, err = w.ReadFrom(r)
	require(err == nil && r.Len() == 0, "fixture")
	return w
}
func exercise(a artifact, mode, lib, keys, inputs, out string) {
	in := read(filepath.Join(keys, a.name), 90000000, a.key)
	var header [3]uint32
	require(binary.Read(in, binary.BigEndian, &header) == nil && header == a.header, "key header")
	pk := groth16.NewProvingKey(ecc.BN254)
	vk := groth16.NewVerifyingKey(ecc.BN254)
	cs := groth16.NewCS(ecc.BN254)
	for _, part := range []io.ReaderFrom{pk, vk, cs} {
		_, err := part.ReadFrom(in)
		require(err == nil, "key decode")
	}
	require(in.Len() == 0, "key length")
	full := loadInput(inputs, a, 0, a.input)
	pub, err := full.Public()
	require(err == nil, "statement")
	control, err := loadInput(inputs, a, 1, a.control).Public()
	require(err == nil, "control")
	verify := func(proof groth16.Proof) {
		require(groth16.Verify(proof, vk, pub) == nil, "proof failed")
		require(groth16.Verify(proof, vk, control) != nil, "wrong statement accepted")
	}
	if mode == "responses" {
		// The driver supplies canonical JSON objects in the Go server's
		// order. Never accept a key or public statement from the response.
		r := read(filepath.Join(out, a.name+".json"), 8192, "")
		body, err := io.ReadAll(r)
		require(err == nil, "response")
		var wire common.Proof
		require(json.Unmarshal(body, &wire) == nil && wire.Resolution == nil &&
			hex.EncodeToString(wire.ProvingKeySha256[:]) == a.key, "response key")
		canonical, err := json.Marshal(&wire)
		require(err == nil && bytes.Equal(canonical, body), "noncanonical proof")
		verify(wire.Proof)
		statement, err := pub.MarshalBinary()
		require(err == nil, "statement encoding")
		fmt.Printf("RESPONSE %s %x %x\n", a.name, sha256.Sum256(statement), sha256.Sum256(body))
		return
	}
	if mode != "consume" {
		proof, err := groth16.Prove(cs, pk, full)
		require(err == nil, "prove")
		verify(proof)
		f, err := os.OpenFile(filepath.Join(out, a.name+"."+lib), os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
		require(err == nil, "scratch file")
		n, err := proof.WriteTo(f)
		require(err == nil && n > 0 && n <= 8192 && f.Close() == nil, "proof encoding")
		if mode == "both" {
			// Independently exercise the production JSON codec with synthetic
			// proofs. These fixtures never count as a provider observation.
			wire := common.Proof{Proof: proof}
			n, err := hex.Decode(wire.ProvingKeySha256[:], []byte(a.key))
			require(err == nil && n == 32, "key pin")
			data, err := json.Marshal(&wire)
			require(err == nil, "response encoding")
			f, err := os.OpenFile(filepath.Join(out, a.name+".json"), os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
			require(err == nil, "response file")
			n, err = f.Write(data)
			require(err == nil && n == len(data) && f.Close() == nil, "write response")
		}
		fmt.Println("LOCAL", lib, a.name, "verified and alternate statement rejected")
	}
	if mode != "produce" && a.header[2] == 0 {
		other := "v0.16.3"
		if lib == other {
			other = "v0.16.4"
		}
		data := read(filepath.Join(out, a.name+"."+other), 8192, "")
		proof := groth16.NewProof(ecc.BN254)
		_, err := proof.ReadFrom(data)
		require(err == nil && data.Len() == 0, "cross-version decode")
		verify(proof)
		fmt.Println("CROSS", other, lib, a.name, "verified and alternate statement rejected")
	}
}
func main() {
	info, ok := debug.ReadBuildInfo()
	require(ok && len(os.Args) == 5, "expected mode, keys, synthetic inputs and scratch")
	lib := version(info, "github.com/consensys/gnark")
	curves := version(info, "github.com/consensys/gnark-crypto")
	mode := os.Args[1]
	require((lib == "v0.16.3" && curves == "v0.21.0" && (mode == "produce" || mode == "consume")) ||
		(lib == "v0.16.4" && curves == "v0.22.0" && (mode == "both" || mode == "responses")), "version or mode")
	for _, a := range pinned {
		// The old release never receives the newer anonymous key.
		if lib == "v0.16.3" && a.header[2] != 0 {
			continue
		}
		exercise(a, mode, lib, os.Args[2], os.Args[3], os.Args[4])
	}
}
