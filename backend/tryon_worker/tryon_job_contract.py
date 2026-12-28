import math
import re
from urllib.parse import unquote, urlsplit

VALID_CATEGORIES = ("tops", "bottoms", "one-pieces")
VALID_PHOTO_TYPES = ("model", "flat-lay")
VALID_TIMESTEPS = (15, 20)
PUBLIC_ID_SEGMENT = re.compile(r"^[A-Za-z0-9_-]+$")


def validate_cloudinary_asset(
    url: str, public_id: str, cloud_name: str
) -> None:
    if (
        not isinstance(public_id, str)
        or len(public_id) > 255
        or not public_id
        or any(
            not segment
            or segment in (".", "..")
            or not PUBLIC_ID_SEGMENT.fullmatch(segment)
            for segment in public_id.split("/")
        )
    ):
        raise ValueError("Invalid Cloudinary try-on public ID")
    if not isinstance(url, str) or len(url) > 2048:
        raise ValueError("Invalid Cloudinary try-on URL")

    parsed = urlsplit(url)
    if (
        parsed.scheme != "https"
        or parsed.hostname != "res.cloudinary.com"
        or parsed.username is not None
        or parsed.password is not None
        or parsed.port is not None
        or parsed.query
        or parsed.fragment
    ):
        raise ValueError("Cloudinary asset URL must use the configured HTTPS host")

    segments = [unquote(segment) for segment in parsed.path.strip("/").split("/")]
    if (
        len(segments) < 5
        or segments[:3] != [cloud_name, "image", "upload"]
    ):
        raise ValueError("Cloudinary asset URL has an unexpected path")
    asset_segments = segments[3:]
    if asset_segments and re.fullmatch(r"v[0-9]+", asset_segments[0]):
        asset_segments = asset_segments[1:]
    public_id_segments = public_id.split("/")
    if len(asset_segments) != len(public_id_segments):
        raise ValueError("Cloudinary URL does not match its public ID")
    expected_segments = public_id_segments[:-1] + [
        public_id_segments[-1] + ".jpg"
    ]
    if asset_segments != expected_segments:
        raise ValueError("Cloudinary URL does not match its public ID")


def validate_job(job_id: str, data: dict, cloud_name: str) -> dict:
    required_fields = {
        "uid",
        "status",
        "person_url",
        "person_public_id",
        "garment_url",
        "garment_public_id",
        "category",
        "garment_photo_type",
        "num_timesteps",
        "guidance_scale",
        "seed",
        "segmentation_free",
        "created_at",
    }
    optional_fields = {"face_check_id"}
    if (
        not isinstance(data, dict)
        or not required_fields.issubset(data)
        or not set(data).issubset(required_fields | optional_fields)
    ):
        raise ValueError("Job fields do not match the supported schema")
    if "face_check_id" in data and not isinstance(data["face_check_id"], str):
        raise ValueError("Invalid face check ID")
    uid = data["uid"]
    if not isinstance(uid, str) or not re.fullmatch(r"[A-Za-z0-9:_-]{1,128}", uid):
        raise ValueError("Invalid user ID")
    if not isinstance(job_id, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,128}", job_id):
        raise ValueError("Invalid job ID")
    validate_cloudinary_asset(
        data["person_url"], data["person_public_id"], cloud_name
    )
    validate_cloudinary_asset(
        data["garment_url"], data["garment_public_id"], cloud_name
    )
    if data["status"] != "pending":
        raise ValueError("Job is not pending")
    if data["category"] not in VALID_CATEGORIES:
        raise ValueError("Unsupported garment category")
    if data["garment_photo_type"] not in VALID_PHOTO_TYPES:
        raise ValueError("Unsupported garment photo type")
    if type(data["num_timesteps"]) is not int or data["num_timesteps"] not in VALID_TIMESTEPS:
        raise ValueError("Unsupported timestep value")
    if type(data["seed"]) is not int or not 0 <= data["seed"] <= 2**31 - 1:
        raise ValueError("Invalid seed")
    if type(data["guidance_scale"]) not in (int, float):
        raise ValueError("Invalid guidance scale")
    if not math.isfinite(data["guidance_scale"]) or not 0 < data["guidance_scale"] <= 10:
        raise ValueError("Invalid guidance scale")
    if data["segmentation_free"] is not True:
        raise ValueError("Unsupported segmentation mode")
    if data["created_at"] is None:
        raise ValueError("Job timestamp is missing")
    return {
        "uid": uid,
        "person_url": data["person_url"],
        "person_public_id": data["person_public_id"],
        "garment_url": data["garment_url"],
        "garment_public_id": data["garment_public_id"],
        "category": data["category"],
        "garment_photo_type": data["garment_photo_type"],
        "num_timesteps": data["num_timesteps"],
        "guidance_scale": float(data["guidance_scale"]),
        "seed": data["seed"],
        "segmentation_free": data["segmentation_free"],
    }
