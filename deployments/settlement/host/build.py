#!/usr/bin/env python3
"""Emit a self-contained, fresh-host CloudFormation template. No credentials or AWS calls."""
import base64
import hashlib
import json
import lzma
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
AMI = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
KIT = ("guard.py", "host_volume.py", "prepare_storage.py", "qualify_volume.py", "storage_monitor.py")


def bundle():
    # Keep the existing paired initializer intact and offline. Include only its reviewed imports.
    checksums = set((ROOT / "docs/review.sha256").read_text().splitlines())
    files = {"bootstrap.py": (HERE / "bootstrap.py").read_text()}
    for name in KIT:
        path = ROOT / "ops/settlement" / name
        raw = path.read_bytes()
        if f"{hashlib.sha256(raw).hexdigest()}  {path.relative_to(ROOT)}" not in checksums:
            raise ValueError(f"{name} does not match the reviewed kit")
        files[name] = raw.decode("utf-8")
    compressed = lzma.compress(json.dumps(files).encode(), preset=9)
    return base64.b64encode(compressed).decode("ascii")


def user_data():
    # Cloud-init runs this once per instance. A second extraction refuses an existing directory.
    script = """#!/usr/bin/python3 -I
import base64,json,lzma,os
from pathlib import Path
os.umask(0o022)
root = Path('/opt/ghost-bootstrap')
root.mkdir()
for name,source in json.loads(lzma.decompress(base64.b64decode('@BUNDLE@'))).items():
    with (root/name).open('x') as out:
        out.write(source)
os.execv('/usr/bin/python3',['python3','-I','-B',str(root/'bootstrap.py'),
    '${StateVolume}','${VaultVolume}','${SignerVolume}','${VolumeGiB}'])
""".replace("@BUNDLE@", bundle())
    if len(script.encode()) + 64 > 16384:
        raise ValueError("EC2 user data exceeds 16 KiB")
    return {"Fn::Base64": {"Fn::Sub": script}}


def ref(name):
    return {"Ref": name}


def template():
    params = {
        "Vpc": {"Type": "AWS::EC2::VPC::Id"},
        "PrivateSubnet": {"Type": "AWS::EC2::Subnet::Id"},
        "Zone": {"Type": "AWS::EC2::AvailabilityZone::Name"},
        "InstanceType": {"Type": "String", "AllowedValues": ["m7i.large", "m7i.xlarge", "m7i.2xlarge"]},
        "VolumeGiB": {"Type": "Number", "AllowedValues": [16, 32, 64, 128]},
        "Ubuntu": {"Type": "AWS::SSM::Parameter::Value<AWS::EC2::Image::Id>",
                   "Default": AMI, "AllowedValues": [AMI]},
    }
    resources = {
        "SessionRole": {
            "Type": "AWS::IAM::Role",
            "Properties": {
                "AssumeRolePolicyDocument": {"Version": "2012-10-17", "Statement": [{
                    "Effect": "Allow", "Principal": {"Service": "ec2.amazonaws.com"},
                    "Action": "sts:AssumeRole",
                }]},
                "Policies": [{"PolicyName": "SessionManager", "PolicyDocument": {
                    "Version": "2012-10-17", "Statement": [{
                        "Effect": "Allow", "Resource": "*", "Action": [
                            "ssm:UpdateInstanceInformation",
                            "ssmmessages:CreateControlChannel", "ssmmessages:OpenControlChannel",
                            "ssmmessages:CreateDataChannel", "ssmmessages:OpenDataChannel",
                        ],
                    }],
                }}],
            },
        },
        "Profile": {"Type": "AWS::IAM::InstanceProfile", "Properties": {"Roles": [ref("SessionRole")]}},
        "Outbound": {
            "Type": "AWS::EC2::SecurityGroup",
            "Properties": {
                "GroupDescription": "Ghost isolated settlement host - outbound HTTPS",
                "VpcId": ref("Vpc"),
                "SecurityGroupEgress": [{"IpProtocol": "tcp", "FromPort": 443, "ToPort": 443,
                                         "CidrIp": "0.0.0.0/0"}],
            },
        },
        "Launch": {
            "Type": "AWS::EC2::LaunchTemplate",
            "Properties": {"LaunchTemplateData": {"MetadataOptions": {
                "HttpTokens": "required", "HttpEndpoint": "enabled", "HttpPutResponseHopLimit": 1,
            }}},
        },
        "Host": {
            "Type": "AWS::EC2::Instance",
            "Properties": {
                "ImageId": ref("Ubuntu"), "InstanceType": ref("InstanceType"),
                "AvailabilityZone": ref("Zone"), "IamInstanceProfile": ref("Profile"),
                "LaunchTemplate": {"LaunchTemplateId": ref("Launch"),
                                   "Version": {"Fn::GetAtt": ["Launch", "LatestVersionNumber"]}},
                "NetworkInterfaces": [{"AssociatePublicIpAddress": False, "DeviceIndex": "0",
                                       "GroupSet": [ref("Outbound")], "SubnetId": ref("PrivateSubnet")}],
                "BlockDeviceMappings": [{"DeviceName": "/dev/sda1", "Ebs": {
                    "Encrypted": True, "VolumeType": "gp3", "VolumeSize": 24, "DeleteOnTermination": True,
                }}],
                "UserData": user_data(),
            },
        },
    }
    outputs = {"Host": {"Value": ref("Host")}}
    for role, device in (("State", "/dev/sdf"), ("Vault", "/dev/sdg"), ("Signer", "/dev/sdh")):
        name = role + "Volume"
        resources[name] = {
            "Type": "AWS::EC2::Volume", "DeletionPolicy": "Retain", "UpdateReplacePolicy": "Retain",
            "Properties": {"AvailabilityZone": ref("Zone"), "Encrypted": True,
                           "Size": 4 if role == "Signer" else ref("VolumeGiB"), "VolumeType": "gp3",
                           "Tags": [{"Key": "Name", "Value": {"Fn::Sub": "${AWS::StackName}-" + role}}]},
        }
        resources[role + "Attachment"] = {
            "Type": "AWS::EC2::VolumeAttachment",
            "Properties": {"InstanceId": ref("Host"), "VolumeId": ref(name), "Device": device},
        }
        outputs[name] = {"Value": ref(name)}
    return {"AWSTemplateFormatVersion": "2010-09-09",
            "Description": "Fresh Ghost storage candidate. No signing material, worker or activation.",
            "Parameters": params, "Resources": resources, "Outputs": outputs}


if __name__ == "__main__":
    print(json.dumps(template(), indent=2))
