"""Offline deployment tests. No AWS calls, block devices, privileged commands or mounts."""
import base64
import io
import json
import lzma
from pathlib import Path
import stat
import sys
import unittest
from unittest.mock import patch, Mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bootstrap
import build

IDS = ["vol-" + digit * 17 for digit in "123"]
GIB = 1 << 30


def disks():
    return [dict(name=f"nvme{i}n1", serial=volume.replace("-", ""),
                 model="Amazon Elastic Block Store", type="disk", ro=False,
                 size=size * GIB, mountpoints=[None], **{"maj:min": f"259:{i}"})
            for i, volume, size in zip((6, 2, 4), IDS, (16, 16, 4))]


class Template(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.template = build.template()
        cls.resources = cls.template["Resources"]
        cls.host = cls.resources["Host"]["Properties"]

    def test_isolated_instance(self):
        net, = self.host["NetworkInterfaces"]
        self.assertFalse(net["AssociatePublicIpAddress"])
        self.assertEqual(net["GroupSet"], [{"Ref": "Outbound"}])
        self.assertNotIn("KeyName", self.host)
        self.assertTrue(self.host["BlockDeviceMappings"][0]["Ebs"]["Encrypted"])
        opts = self.resources["Launch"]["Properties"]["LaunchTemplateData"]["MetadataOptions"]
        self.assertEqual((opts["HttpTokens"], opts["HttpPutResponseHopLimit"]), ("required", 1))
        group = self.resources["Outbound"]["Properties"]
        self.assertNotIn("SecurityGroupIngress", group)
        self.assertEqual(group["SecurityGroupEgress"], [
            dict(IpProtocol="tcp", FromPort=443, ToPort=443, CidrIp="0.0.0.0/0")])
        policy, = self.resources["SessionRole"]["Properties"]["Policies"]
        statement, = policy["PolicyDocument"]["Statement"]
        self.assertEqual(set(statement["Action"]), {
            "ssm:UpdateInstanceInformation", "ssmmessages:CreateControlChannel",
            "ssmmessages:OpenControlChannel", "ssmmessages:CreateDataChannel",
            "ssmmessages:OpenDataChannel"})

    def test_separate_blank_persistent_volumes(self):
        slots = set()
        for role in ("State", "Vault", "Signer"):
            volume = self.resources[role + "Volume"]
            self.assertEqual(volume["DeletionPolicy"], "Retain")
            self.assertEqual(volume["UpdateReplacePolicy"], "Retain")
            props = volume["Properties"]
            self.assertNotIn("SnapshotId", props)
            self.assertTrue(props["Encrypted"])
            self.assertEqual(props["VolumeType"], "gp3")
            attach = self.resources[role + "Attachment"]["Properties"]
            self.assertEqual(attach["VolumeId"], {"Ref": role + "Volume"})
            self.assertEqual(attach["InstanceId"], {"Ref": "Host"})
            slots.add(attach["Device"])
        self.assertEqual(len(slots), 3)

    def test_embedded_kit_is_exact_and_fits(self):
        script = self.host["UserData"]["Fn::Base64"]["Fn::Sub"]
        bundle = build.bundle()
        self.assertIn(bundle, script)
        files = json.loads(lzma.decompress(base64.b64decode(bundle, validate=True)))
        self.assertEqual(set(files), {*build.KIT, "bootstrap.py"})
        for name in build.KIT:
            self.assertEqual(files[name].encode(), (build.ROOT / "ops/settlement" / name).read_bytes())
        self.assertEqual(files["bootstrap.py"], Path(bootstrap.__file__).read_text())
        for key, value in zip(("StateVolume", "VaultVolume", "SignerVolume", "VolumeGiB"), IDS + ["128"]):
            token = "$" + "{" + key + "}"
            self.assertIn(token, script)
            script = script.replace(token, value)
        self.assertLessEqual(len(script.encode()), 16384)
        compile(script, "<first-boot>", "exec")
        self.assertNotIn("https:", script)

    def test_unreviewed_kit_refused(self):
        with patch.object(Path, "read_bytes", return_value=b"changed"), self.assertRaises(ValueError):
            build.bundle()


class Bootstrap(unittest.TestCase):
    def setUp(self):
        self.rows = disks()
        with patch.object(bootstrap, "inventory", return_value=self.rows):
            self.plan = bootstrap.discover(IDS, 16)

    def test_serial_order_and_late_attachment(self):
        self.rows[0]["serial"] = IDS[0]
        with patch.object(bootstrap, "inventory", side_effect=[self.rows[1:], self.rows[::-1]]), \
                patch.object(bootstrap.time, "sleep"):
            plan = bootstrap.discover(IDS, 16)
        self.assertEqual([d["device"] for d in plan], ["/dev/nvme6n1", "/dev/nvme2n1", "/dev/nvme4n1"])
        self.assertEqual([d["mount"] for d in plan], list(bootstrap.MOUNTS))

    def test_bad_inventory(self):
        for changed in (dict(name="sda"), dict(name="../nvme1n1"), dict(type="part"),
                        dict(model="Instance Storage"), dict(size=4 * GIB), dict(ro=True),
                        dict(children=[{}]), dict(mountpoints=["/"])):
            with self.subTest(changed=changed), self.assertRaises(RuntimeError):
                bootstrap.resolve([self.rows[0] | changed], IDS[0], 16 * GIB)
        with self.assertRaises(RuntimeError):
            bootstrap.resolve(self.rows * 2, IDS[0], 16 * GIB)
        with self.assertRaises(RuntimeError):
            bootstrap.discover([IDS[0]] * 3, 16)
        self.rows[1]["maj:min"] = self.rows[0]["maj:min"]
        with patch.object(bootstrap, "inventory", return_value=self.rows), self.assertRaises(RuntimeError):
            bootstrap.discover(IDS, 16)

    def test_changed_attachment_prevents_format(self):
        self.rows[0]["serial"] = IDS[2]
        with patch.object(bootstrap, "inventory", return_value=self.rows), \
                patch.object(bootstrap, "run") as run, patch.object(bootstrap.os, "open") as opened:
            with self.assertRaisesRegex(RuntimeError, "device changed"):
                bootstrap.initialize(self.plan[0], None)
            opened.assert_not_called()
            run.assert_not_called()

    def test_changed_node_prevents_format(self):
        with patch.object(bootstrap, "inventory", return_value=self.rows), \
                patch.object(bootstrap.os, "open", return_value=17), patch.object(bootstrap.os, "close"), \
                patch.object(bootstrap.os, "fstat", return_value=Mock(st_mode=stat.S_IFBLK, st_rdev=0)), \
                patch.object(bootstrap, "run") as run:
            with self.assertRaisesRegex(RuntimeError, "device replaced"):
                bootstrap.initialize(self.plan[0], None)
            run.assert_not_called()

    def test_all_bytes_required(self):
        raw = bytes((4 << 20) + 1)
        bootstrap.blank(io.BytesIO(raw), len(raw))
        for bad in (raw[:-1], raw + b"\0", raw[:-1] + b"x", b"x" + raw[1:]):
            with self.assertRaises(RuntimeError):
                bootstrap.blank(io.BytesIO(bad), len(raw))

    def test_last_dirty_disk_stops_every_write(self):
        with patch.object(bootstrap, "check", side_effect=[None, None, RuntimeError("dirty")]), \
                patch.object(Path, "mkdir") as mkdir, patch.object(bootstrap, "run") as run, \
                patch.object(bootstrap, "initialize") as initialize:
            with self.assertRaisesRegex(RuntimeError, "dirty"):
                bootstrap.setup(self.plan)
            mkdir.assert_not_called()
            initialize.assert_not_called()
            run.assert_not_called()

    def test_nonroot_pair_excludes_signer(self):
        with patch.object(bootstrap, "run", return_value='{"result":"pair_prepared","release":"BLOCKED"}') as run:
            bootstrap.prepare(self.plan)
        args = run.call_args.args
        self.assertEqual(args[:4], ("/usr/sbin/runuser", "-u", "ghost", "--"))
        self.assertIn("--prepare", args)
        for disk in self.plan[:2]:
            self.assertIn(disk["mount"], args)
            self.assertIn(disk["device"], args)
            self.assertIn(disk["uuid"].replace("-", ""), args)
        self.assertNotIn(self.plan[2]["mount"], args)
        with patch.object(bootstrap, "run", return_value='{"result":"pair_checked"}'), self.assertRaises(RuntimeError):
            bootstrap.prepare(self.plan)


if __name__ == "__main__":
    unittest.main()
