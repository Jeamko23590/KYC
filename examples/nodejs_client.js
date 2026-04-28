#!/usr/bin/env node
/**
 * Example Node.js client for Face Recognition API
 */

const FormData = require('form-data');
const fs = require('fs');
const axios = require('axios');

// Configuration
const API_URL = process.env.API_URL || 'http://localhost:8080/api/v1';
const API_KEY = process.env.FACE_API_KEY || 'frapi_demo_key_12345678901234567890123456789012';

class FaceRecognitionClient {
  constructor(apiUrl = API_URL, apiKey = API_KEY) {
    this.apiUrl = apiUrl;
    this.apiKey = apiKey;
    this.headers = { 'X-API-Key': apiKey };
  }

  async healthCheck() {
    const response = await axios.get(
      this.apiUrl.replace('/api/v1', '') + '/health'
    );
    return response.data;
  }

  async verifyStudent(idImagePath, faceImagePath, livenessImages = []) {
    const form = new FormData();
    form.append('id_image', fs.createReadStream(idImagePath));
    form.append('face_image', fs.createReadStream(faceImagePath));

    livenessImages.forEach(img => {
      form.append('liveness_images', fs.createReadStream(img));
    });

    const response = await axios.post(`${this.apiUrl}/verify`, form, {
      headers: {
        ...form.getHeaders(),
        ...this.headers
      },
      timeout: 30000
    });

    return response.data;
  }

  async scanId(idImagePath) {
    const form = new FormData();
    form.append('image', fs.createReadStream(idImagePath));

    const response = await axios.post(`${this.apiUrl}/scan-id`, form, {
      headers: {
        ...form.getHeaders(),
        ...this.headers
      },
      timeout: 30000
    });

    return response.data;
  }

  async verifyFace(studentId, faceImagePath, livenessImages = []) {
    const form = new FormData();
    form.append('student_id', studentId);
    form.append('image', fs.createReadStream(faceImagePath));

    livenessImages.forEach(img => {
      form.append('liveness_images', fs.createReadStream(img));
    });

    const response = await axios.post(`${this.apiUrl}/verify-face`, form, {
      headers: {
        ...form.getHeaders(),
        ...this.headers
      },
      timeout: 30000
    });

    return response.data;
  }

  async registerStudent(studentData, faceImages) {
    const form = new FormData();
    
    Object.keys(studentData).forEach(key => {
      form.append(key, studentData[key]);
    });

    faceImages.forEach(img => {
      form.append('face_images', fs.createReadStream(img));
    });

    const response = await axios.post(`${this.apiUrl}/register`, form, {
      headers: {
        ...form.getHeaders(),
        ...this.headers
      },
      timeout: 30000
    });

    return response.data;
  }

  async getStudent(studentId) {
    const response = await axios.get(`${this.apiUrl}/student/${studentId}`, {
      headers: this.headers,
      timeout: 30000
    });

    return response.data;
  }
}

async function main() {
  const client = new FaceRecognitionClient();

  // Health check
  console.log('🔍 Checking API health...');
  const health = await client.healthCheck();
  console.log(`✅ API Status: ${health.status}`);
  console.log(`   Version: ${health.version}`);
  console.log();

  // Example usage
  console.log('📋 Example Usage:');
  console.log('   Verify: node nodejs_client.js verify <id_card.jpg> <face.jpg>');
  console.log('   Scan ID: node nodejs_client.js scan-id <id_card.jpg>');
  console.log('   Verify Face: node nodejs_client.js verify-face <student_id> <face.jpg>');
  console.log('   Register: node nodejs_client.js register <id> <name> <dept> <year> <email> <face1.jpg> [face2.jpg ...]');
  console.log('   Get Student: node nodejs_client.js get-student <student_id>');
  console.log();

  // Command line interface
  const args = process.argv.slice(2);
  if (args.length === 0) return;

  const command = args[0];

  try {
    if (command === 'verify' && args.length >= 3) {
      console.log('🔍 Verifying student...');
      const result = await client.verifyStudent(args[1], args[2]);
      printResult(result);

    } else if (command === 'scan-id' && args.length >= 2) {
      console.log('🔍 Scanning ID card...');
      const result = await client.scanId(args[1]);
      printResult(result);

    } else if (command === 'verify-face' && args.length >= 3) {
      console.log(`🔍 Verifying face for student ${args[1]}...`);
      const result = await client.verifyFace(args[1], args[2]);
      printResult(result);

    } else if (command === 'register' && args.length >= 7) {
      const studentData = {
        student_id: args[1],
        name: args[2],
        department: args[3],
        year: args[4],
        email: args[5]
      };
      const faceImages = args.slice(6);
      console.log(`📝 Registering student ${studentData.name}...`);
      const result = await client.registerStudent(studentData, faceImages);
      printResult(result);

    } else if (command === 'get-student' && args.length >= 2) {
      console.log(`🔍 Getting student info for ${args[1]}...`);
      const result = await client.getStudent(args[1]);
      printResult(result);

    } else {
      console.log('❌ Invalid command or missing arguments');
    }
  } catch (error) {
    console.error('❌ Error:', error.message);
    if (error.response) {
      console.error('   Response:', error.response.data);
    }
  }
}

function printResult(result) {
  console.log(JSON.stringify(result, null, 2));
  console.log();

  if (result.success) {
    console.log('✅ Success!');
    if (result.verified) {
      const student = result.student || {};
      console.log(`   Student: ${student.name} (${student.displayId})`);
      const verification = result.verification || {};
      if (verification.similarity) {
        console.log(`   Similarity: ${(verification.similarity * 100).toFixed(1)}%`);
      }
    }
  } else {
    console.log(`❌ Failed: ${result.message || 'Unknown error'}`);
  }
}

if (require.main === module) {
  main().catch(console.error);
}

module.exports = FaceRecognitionClient;
