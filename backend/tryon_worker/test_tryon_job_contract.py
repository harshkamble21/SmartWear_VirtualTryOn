from datetime import datetime, timezone

import pytest

from tryon_job_contract import validate_cloudinary_asset, validate_job

CLOUD_NAME = "swffcbyf"


def valid_job():
    uid = "anonUser_123"
    job_id = "jobAbc123"
    return job_id, {
        "uid": uid,
        "status": "pending",
        "person_url": (
            f"https://res.cloudinary.com/{CLOUD_NAME}/image/upload/"
            "v123/randomPersonId.jpg"
        ),
        "person_public_id": "randomPersonId",
        "garment_url": (
            f"https://res.cloudinary.com/{CLOUD_NAME}/image/upload/"
            "v124/randomGarmentId.jpg"
        ),
        "garment_public_id": "randomGarmentId",
        "category": "tops",
        "garment_photo_type": "flat-lay",
        "num_timesteps": 20,
        "guidance_scale": 1.5,
        "seed": 42,
        "segmentation_free": True,
        "created_at": datetime.now(timezone.utc),
    }


def test_accepts_valid_job_and_returns_validated_inference_arguments():
    job_id, data = valid_job()

    result = validate_job(job_id, data, CLOUD_NAME)

    assert result["uid"] == data["uid"]
    assert result["category"] == "tops"
    assert result["num_timesteps"] == 20
    assert result["guidance_scale"] == 1.5
    assert result["person_url"] == data["person_url"]
    assert result["garment_public_id"] == data["garment_public_id"]


def test_accepts_catalogue_garment_asset_from_products_folder():
    job_id, data = valid_job()
    data["garment_url"] = (
        f"https://res.cloudinary.com/{CLOUD_NAME}/image/upload/"
        "v456/smartwear/products/linen-shirt.jpg"
    )
    data["garment_public_id"] = "smartwear/products/linen-shirt"

    result = validate_job(job_id, data, CLOUD_NAME)

    assert result["garment_url"] == data["garment_url"]
    assert result["garment_public_id"] == data["garment_public_id"]


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("person_url", "https://attacker.invalid/image.jpg"),
        (
            "person_url",
            "https://res.cloudinary.com/other/image/upload/smartwear/tryon/person.jpg",
        ),
        ("garment_public_id", "../tryon/item"),
        ("category", "invalid"),
        ("garment_photo_type", "unknown"),
        ("num_timesteps", True),
        ("seed", -1),
        ("guidance_scale", float("inf")),
        ("segmentation_free", False),
        ("created_at", None),
        ("status", "done"),
    ],
)
def test_rejects_invalid_or_untrusted_job_fields(field, value):
    job_id, data = valid_job()
    data[field] = value

    with pytest.raises(ValueError):
        validate_job(job_id, data, CLOUD_NAME)


def test_rejects_unknown_fields():
    job_id, data = valid_job()
    data["result_url"] = (
        f"https://res.cloudinary.com/{CLOUD_NAME}/image/upload/"
        "smartwear/tryon/result.jpg"
    )

    with pytest.raises(ValueError, match="schema"):
        validate_job(job_id, data, CLOUD_NAME)


def test_rejects_job_id_with_invalid_characters():
    _, data = valid_job()

    with pytest.raises(ValueError, match="job ID"):
        validate_job("../job", data, CLOUD_NAME)


@pytest.mark.parametrize(
    ("url", "public_id"),
    [
        (
            "https://res.cloudinary.com/swffcbyf/image/upload/"
            "not-the-id.jpg",
            "expected",
        ),
        (
            "https://res.cloudinary.com/swffcbyf.evil.invalid/image/upload/"
            "id.jpg",
            "id",
        ),
        (
            "http://res.cloudinary.com/swffcbyf/image/upload/"
            "id.jpg",
            "id",
        ),
        (
            "https://res.cloudinary.com/swffcbyf/image/upload/"
            "id.jpg?redirect=evil",
            "id",
        ),
    ],
)
def test_rejects_cloudinary_url_mismatch_and_non_https(url, public_id):
    with pytest.raises(ValueError):
        validate_cloudinary_asset(url, public_id, CLOUD_NAME)
