// Read-only compatibility check for the four public Ghost SPR artifacts.
// No setup, proving, signing, key conversion, file output, or RPC.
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
	"runtime/debug"

	"github.com/consensys/gnark-crypto/ecc"
	"github.com/consensys/gnark/backend/groth16"
)

type artifact struct {
	size   int64
	header [3]uint32
	object string
}

var pinned = map[string]artifact{
	"22437f8f22194cb10bf8938a4c66c634d75f6d2abf4c8ed0b1f4c4e3ba9a09fe": {9278456, [3]uint32{1, 2, 0}, "0.16.3"},
	"4695b1c2e454fd05c6a50f1deb35bb93df2951caa948a8ce187379d149892b21": {17437749, [3]uint32{2, 4, 0}, "0.16.3"},
	"f24e44410cb5d321676da222f7c29d3d2f018f89ad8f94fc0ae4a678930574dd": {25460471, [3]uint32{3, 4, 0}, "0.16.3"},
	"be870f661af275e750811807628d07117a6ff353d6dd69695e16940bbea4f016": {89967710, [3]uint32{1, 2, 1}, "0.16.4"},
}

func require(ok bool, why string) {
	if !ok {
		fmt.Fprintln(os.Stderr, why)
		os.Exit(1)
	}
}
func version(info *debug.BuildInfo, name string) string {
	for _, dep := range info.Deps {
		if dep.Path == name && dep.Replace == nil {
			return dep.Version
		}
	}
	return ""
}

type segment interface {
	io.ReaderFrom
	io.WriterTo
}

func main() {
	info, ok := debug.ReadBuildInfo()
	require(ok && len(os.Args) == 1, "expected one artifact on standard input")
	lib := version(info, "github.com/consensys/gnark")
	curves := version(info, "github.com/consensys/gnark-crypto")
	require((lib == "v0.16.3" && curves == "v0.21.0") || (lib == "v0.16.4" && curves == "v0.22.0"), "unexpected reader")
	raw, err := io.ReadAll(io.LimitReader(os.Stdin, 89967711))
	require(err == nil, "read failed")
	digest := sha256.Sum256(raw)
	id := hex.EncodeToString(digest[:])
	a, ok := pinned[id]
	require(ok && a.size == int64(len(raw)), "artifact pin mismatch")
	require(lib != "v0.16.3" || a.object == "0.16.3", "unexpected reader direction")
	in := bytes.NewReader(raw)
	var header [3]uint32
	require(binary.Read(in, binary.BigEndian, &header) == nil && header == a.header, "incorrect transfer header")
	pk := groth16.NewProvingKey(ecc.BN254)
	vk := groth16.NewVerifyingKey(ecc.BN254)
	cs := groth16.NewCS(ecc.BN254)
	// Standard checked decoders only. Measure each boundary from the reader.
	// Re-serialize to a digest sink, without storing or replacing an artifact.
	parts := map[string]any{}
	for i, part := range []segment{pk, vk, cs} {
		start := len(raw) - in.Len()
		if i == 2 {
			// gnark system.WriteTo starts with totalLen, major, minor and patch.
			require(in.Len() >= 32, "short constraint system")
			h := raw[start : start+32]
			u := binary.LittleEndian.Uint64
			require(u(h) == uint64(in.Len()-32) && fmt.Sprintf("%d.%d.%d", u(h[8:]), u(h[16:]), u(h[24:])) == a.object, "constraint system header mismatch")
		}
		_, err := part.ReadFrom(in)
		stop := len(raw) - in.Len()
		require(err == nil && start < stop, "decoder rejected artifact")
		source := sha256.Sum256(raw[start:stop])
		out := sha256.New()
		count, err := part.WriteTo(out)
		require(err == nil, "writer failed")
		name := []string{"pk", "vk", "cs"}[i]
		parts[name] = map[string]any{"length": stop - start, "source": hex.EncodeToString(source[:]), "encoded": hex.EncodeToString(out.Sum(nil)), "written": count, "identical": bytes.Equal(source[:], out.Sum(nil))}
	}
	require(in.Len() == 0, "trailing data")
	result := map[string]any{
		"artifact": id, "reader": lib, "crypto": curves, "object": a.object, "parts": parts,
		"constraints": cs.GetNbConstraints(), "public": cs.GetNbPublicVariables(), "internal": cs.GetNbInternalVariables(), "secret": cs.GetNbSecretVariables(), "vk_public": vk.NbPublicWitness(),
	}
	line, err := json.Marshal(result)
	require(err == nil, "report encoding failed")
	fmt.Printf("GHOST_READER %s\n", line)
}
