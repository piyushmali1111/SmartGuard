#include <WiFi.h>           // Replace with <ESP8266WiFi.h> if using ESP8266
#include <FirebaseESP32.h>  // Replace with <FirebaseESP8266.h> if using ESP8266

#define NODE_ID "node1"   // Change to "node2", "node3" before flashing each device
#define WIFI_SSID "YourWiFiName"
#define WIFI_PASSWORD "YourWiFiPassword"
#define FIREBASE_HOST "your-project.firebaseio.com"
#define FIREBASE_AUTH "your-database-secret"

// RSSI sliding window for variance calculation
const int WINDOW_SIZE = 20;
float rssiBuffer[WINDOW_SIZE];
int bufferIndex = 0;
bool bufferFull = false;
const float VARIANCE_THRESHOLD = 5.0;

FirebaseData fbdo;
FirebaseAuth auth;
FirebaseConfig config;

void setup() {
  Serial.begin(115200);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) delay(300);
  
  config.host = FIREBASE_HOST;
  config.signer.tokens.legacy_token = FIREBASE_AUTH;
  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);
}

void loop() {
  // Read RSSI between this node and the WiFi router
  float rssi = WiFi.RSSI();

  // Add to sliding window
  rssiBuffer[bufferIndex] = rssi;
  bufferIndex = (bufferIndex + 1) % WINDOW_SIZE;
  if (bufferIndex == 0) bufferFull = true;

  // Calculate variance
  int count = bufferFull ? WINDOW_SIZE : bufferIndex;
  float sum = 0;
  for (int i = 0; i < count; i++) sum += rssiBuffer[i];
  float mean = sum / count;
  float variance = 0;
  for (int i = 0; i < count; i++)
    variance += (rssiBuffer[i] - mean) * (rssiBuffer[i] - mean);
  variance /= count;

  // Determine presence
  bool presence = (variance > VARIANCE_THRESHOLD);

  // Write to Firebase
  String path = "/rssi/" + String(NODE_ID);
  Firebase.setFloat(fbdo, path + "/value", rssi);
  Firebase.setFloat(fbdo, path + "/variance", variance);
  Firebase.setTimestamp(fbdo, path + "/timestamp");

  delay(200); // 5 readings per second
}
