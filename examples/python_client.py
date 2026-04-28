#!/usr/bin/env python3
"""
Example Python client for Face Recognition API
"""

import requests
import sys
import os

# Configuration
API_URL = "http://localhost:8080/api/v1"
API_KEY = os.getenv("FACE_API_KEY", "frapi_demo_key_12345678901234567890123456789012")


class FaceRecognitionClient:
    def __init__(self, api_url=API_URL, api_key=API_KEY):
        self.api_url = api_url
        self.api_key = api_key
        self.headers = {"X-API-Key": api_key}

    def health_check(self):
        """Check API health"""
        response = requests.get(f"{self.api_url.replace('/api/v1', '')}/health")
        return response.json()

    def verify_student(self, id_image_path, face_image_path, liveness_images=None):
        """Complete verification flow"""
        files = {
            "id_image": open(id_image_path, "rb"),
            "face_image": open(face_image_path, "rb"),
        }

        if liveness_images:
            files["liveness_images"] = [
                open(img, "rb") for img in liveness_images
            ]

        try:
            response = requests.post(
                f"{self.api_url}/verify",
                headers=self.headers,
                files=files,
                timeout=30,
            )
            return response.json()
        finally:
            # Close file handles
            for f in files.values():
                if isinstance(f, list):
                    for item in f:
                        item.close()
                else:
                    f.close()

    def scan_id(self, id_image_path):
        """Scan ID card to extract student ID"""
        with open(id_image_path, "rb") as img:
            response = requests.post(
                f"{self.api_url}/scan-id",
                headers=self.headers,
                files={"image": img},
                timeout=30,
            )
            return response.json()

    def verify_face(self, student_id, face_image_path, liveness_images=None):
        """Verify face against registered student"""
        files = {"image": open(face_image_path, "rb")}
        data = {"student_id": student_id}

        if liveness_images:
            files["liveness_images"] = [
                open(img, "rb") for img in liveness_images
            ]

        try:
            response = requests.post(
                f"{self.api_url}/verify-face",
                headers=self.headers,
                files=files,
                data=data,
                timeout=30,
            )
            return response.json()
        finally:
            for f in files.values():
                if isinstance(f, list):
                    for item in f:
                        item.close()
                else:
                    f.close()

    def register_student(self, student_data, face_images):
        """Register new student"""
        files = {
            "face_images": [open(img, "rb") for img in face_images]
        }

        try:
            response = requests.post(
                f"{self.api_url}/register",
                headers=self.headers,
                files=files,
                data=student_data,
                timeout=30,
            )
            return response.json()
        finally:
            for f in files["face_images"]:
                f.close()

    def get_student(self, student_id):
        """Get student information"""
        response = requests.get(
            f"{self.api_url}/student/{student_id}",
            headers=self.headers,
            timeout=30,
        )
        return response.json()


def main():
    """Example usage"""
    client = FaceRecognitionClient()

    # Health check
    print("🔍 Checking API health...")
    health = client.health_check()
    print(f"✅ API Status: {health['status']}")
    print(f"   Version: {health['version']}")
    print()

    # Example 1: Complete verification
    print("📋 Example 1: Complete Verification")
    print("   Usage: python python_client.py verify <id_card.jpg> <face.jpg>")
    print()

    # Example 2: Two-step verification
    print("📋 Example 2: Two-Step Verification")
    print("   Step 1: python python_client.py scan-id <id_card.jpg>")
    print("   Step 2: python python_client.py verify-face <student_id> <face.jpg>")
    print()

    # Example 3: Register student
    print("📋 Example 3: Register Student")
    print("   Usage: python python_client.py register <student_id> <name> <dept> <year> <email> <face1.jpg> [face2.jpg ...]")
    print()

    # Example 4: Get student info
    print("📋 Example 4: Get Student Info")
    print("   Usage: python python_client.py get-student <student_id>")
    print()

    # Command line interface
    if len(sys.argv) < 2:
        return

    command = sys.argv[1]

    if command == "verify" and len(sys.argv) >= 4:
        id_image = sys.argv[2]
        face_image = sys.argv[3]
        print(f"🔍 Verifying student...")
        result = client.verify_student(id_image, face_image)
        print_result(result)

    elif command == "scan-id" and len(sys.argv) >= 3:
        id_image = sys.argv[2]
        print(f"🔍 Scanning ID card...")
        result = client.scan_id(id_image)
        print_result(result)

    elif command == "verify-face" and len(sys.argv) >= 4:
        student_id = sys.argv[2]
        face_image = sys.argv[3]
        print(f"🔍 Verifying face for student {student_id}...")
        result = client.verify_face(student_id, face_image)
        print_result(result)

    elif command == "register" and len(sys.argv) >= 8:
        student_data = {
            "student_id": sys.argv[2],
            "name": sys.argv[3],
            "department": sys.argv[4],
            "year": sys.argv[5],
            "email": sys.argv[6],
        }
        face_images = sys.argv[7:]
        print(f"📝 Registering student {student_data['name']}...")
        result = client.register_student(student_data, face_images)
        print_result(result)

    elif command == "get-student" and len(sys.argv) >= 3:
        student_id = sys.argv[2]
        print(f"🔍 Getting student info for {student_id}...")
        result = client.get_student(student_id)
        print_result(result)

    else:
        print("❌ Invalid command or missing arguments")


def print_result(result):
    """Pretty print API result"""
    import json
    print(json.dumps(result, indent=2))
    print()

    if result.get("success"):
        print("✅ Success!")
        if result.get("verified"):
            student = result.get("student", {})
            print(f"   Student: {student.get('name')} ({student.get('displayId')})")
            verification = result.get("verification", {})
            if "similarity" in verification:
                print(f"   Similarity: {verification['similarity']:.2%}")
    else:
        print(f"❌ Failed: {result.get('message', 'Unknown error')}")


if __name__ == "__main__":
    main()
