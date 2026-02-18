# AI Workout Screen - Advanced Real-Time Workout Feature

## Overview

The **AI Workout Screen** (`ai_workout_screen.dart`) is an advanced, AI-powered workout page that provides real-time feedback and guidance using body pose detection. This feature allows users to perform various exercises while receiving instant feedback on their form, rep counting, and personalized AI-driven tips.

## Key Features

### 🎯 Real-Time Body Detection
- **Full-body pose detection** using Google ML Kit's pose detection API
- **33-point body landmark tracking** (shoulders, elbows, wrists, hips, knees, ankles, etc.)
- **Skeleton visualization** overlay showing body joints and connections
- Toggle skeleton display on/off for better visibility

### 📊 Form Analysis & Scoring
- **Form Score (0-100%)**: Real-time form quality assessment
- **Angle Measurement**: Track joint angles in degrees
- **Posture Status**: Real-time status updates (Good Form, Needs Adjustment, etc.)
- **Average Form Score**: Tracks and averages form quality over time

### 💪 Supported Exercises
1. **Push Up** - Monitors arm extension angles and body alignment
2. **Squat** - Tracks knee depth and squat form
3. **Bicep Curl** - Measures curl angle and form
4. **Plank** - Monitors body alignment and hold quality
5. **Jumping Jack** - Detects arm height and timing
6. **Lunges** - Tracks leg depth and stability

### 🤖 AI-Powered Feedback
- **Real-Time Suggestions**: Contextual tips based on current form
- **Gemini AI Integration**: Uses Firebase AI (Gemini 2.0 Flash) for intelligent coaching
- **Personalized Tips**: Get specific improvement suggestions
- **Feedback History**: View all AI coaching tips from current session

### 📈 Workout Metrics
- **Rep Counter**: Automatic rep counting based on movement analysis
- **Set Tracking**: Manual set management
- **Calorie Estimation**: Estimates calories burned during workout
- **Workout Duration**: Tracks elapsed time
- **Form Consistency**: Monitors form quality across all reps

### 🎥 Camera Controls
- **Front/Back Camera Switching**: Toggle between different camera angles
- **High-Resolution Processing**: Optimized for accurate pose detection
- **Live Preview**: Real-time camera feed with pose skeleton overlay

## Technical Implementation

### Architecture
```
AiWorkoutScreen (StatefulWidget)
├── Camera Setup & Initialization
├── Pose Detector Initialization (ML Kit)
├── Image Processing Pipeline
├── Workout-Specific Analysis
├── AI Feedback Generation (Firebase AI)
├── Metrics Tracking & Display
└── UI Components & Controls
```

### Core Components

#### 1. **Pose Detection System**
```dart
Future<void> _initializePoseDetector()
- Initializes ML Kit Pose Detector
- Configures accurate detection model
- Sets up stream mode for real-time processing
```

#### 2. **Image Processing**
```dart
Future<void> _processImage(CameraImage image)
- Captures frames from camera stream
- Converts to proper format for ML Kit
- Detects poses in real-time
- Updates UI with detection results
```

#### 3. **Exercise-Specific Analysis**
Each exercise has dedicated analysis function:
- `_analyzePushUp()` - Tracks arm angles and body alignment
- `_analyzeSquat()` - Monitors knee angles
- `_analyzeBicepCurl()` - Measures curl progression
- `_analyzePlank()` - Checks body straightness
- `_analyzeJumpingJack()` - Detects arm height
- `_analyzeLunges()` - Tracks leg depth

#### 4. **AI Feedback Generation**
```dart
Future<void> _generateAiFeedback()
- Calls Firebase AI Service (Gemini)
- Sends workout metrics to AI
- Gets personalized coaching tips
- Updates feedback display
```

### Data Flow
```
Camera Frame
    ↓
Image Processing
    ↓
Pose Detection (ML Kit)
    ↓
Landmark Extraction
    ↓
Exercise Analysis
    ↓
Form Score Calculation
    ↓
Rep Detection
    ↓
AI Feedback (Optional)
    ↓
UI Update
```

## Usage

### Starting a Workout

1. Navigate to **AI Workouts** from the dashboard
2. Tap **Advanced AI Workout** card
3. Select your desired exercise from the dropdown menu
4. Position yourself in front of the camera (full body visible)
5. Start performing the exercise

### During Workout

- **Form Score**: Monitor real-time form quality (0-100%)
- **Reps**: Automatic rep counting appears as you complete movements
- **Status Feedback**: Read real-time status messages (Good Form, Adjust, etc.)
- **AI Tips**: Tap "AI Tips" button for Gemini-powered coaching
- **Camera Toggle**: Switch between front and back camera as needed
- **Skeleton Toggle**: Show/hide pose skeleton overlay

### Saving Your Workout

1. Perform at least 1 rep
2. Tap **Save Workout** button
3. Review workout summary in dialog:
   - Exercise type
   - Reps completed
   - Form score percentage
   - Calories burned
   - Duration
4. Confirm to save to Firebase

## Exercise Detection Logic

### Push Up Detection
- Arm angle < 45°: Full descent
- Arm angle > 130°: Full extension (rep counted)
- Body alignment: Checks shoulder-to-hip distance
- Scoring: Awards points for depth and alignment

### Squat Detection
- Knee angle < 90°: Deep squat (rep counted)
- Knee angle 90-110°: Partial rep (encourages deeper)
- Form score increases with depth and stability

### Plank Detection
- Body straightness: Shoulder-to-hip alignment
- Perfect form: < 50px deviation
- Good form: < 100px deviation
- Maintains form for duration of hold

### Jumping Jack Detection
- Arm height above nose level: Rep counted
- Tracks vertical hand position
- Detects up/down cycles

### Bicep Curl Detection
- Arm angle < 50°: Full curl (rep counted)
- Arm angle 50-100°: Partial curl (encourages completion)
- Maintains steady shoulder position

### Lunges Detection
- Knee depth > 100px: Deep lunge (rep counted)
- Tracks front leg descent
- Monitors leg stability

## UI Components

### Header Section
- Exercise selection dropdown
- Current workout type display
- Gradient background for visual appeal

### Metrics Display
- **REPS**: Current rep count in cyan
- **FORM**: Form score percentage in status color
- **CALORIES**: Estimated calories burned in orange

### Status Panel
- Current posture status with emoji indicators
- Real-time angle measurement
- Color-coded feedback (Green=Good, Orange=Warning, Red=Correction needed)

### AI Feedback Box
- Displays Gemini AI coaching tips
- Purple gradient background
- Psychology icon for AI designation

### Control Buttons
- **Save Workout**: Green button to save session to Firebase
- **Switch Camera**: Toggle front/back camera
- **Toggle Skeleton**: Show/hide pose overlay
- **Close**: Return to menu

### Pose Skeleton Overlay
- Green landmarks (joints)
- Connecting lines showing body structure
- Auto-scales to camera dimensions
- Only visible when enabled

## API Integration

### Firebase AI (Gemini 2.0)
```dart
Future<String> generateAiFeedback({
  required String workoutType,
  required int reps,
  required double averageAngle,
  required String postureStatus,
})
```
Returns personalized coaching feedback based on current workout metrics.

### Google ML Kit Pose Detection
- Model: Accurate (high-accuracy pose detection)
- Mode: Stream (real-time frame processing)
- Landmarks: 33 body keypoints
- Confidence threshold: 0.5

## Performance Optimization

1. **Frame Skipping**: Processes frames efficiently to prevent lag
2. **Lazy Loading**: AI feedback only generated on button tap or every 5 reps
3. **Memory Management**: Limits form scores list to 10 recent values
4. **Battery Optimization**: Uses stream mode for continuous but efficient processing
5. **Resolution**: Uses high resolution with optimized image format

## Error Handling

- **Camera Not Available**: Shows initialization message
- **Pose Not Detected**: Updates status to "NO BODY DETECTED"
- **Partial Body**: Displays "BODY NOT FULLY VISIBLE"
- **Analysis Errors**: Gracefully handles exceptions with user feedback

## Testing Requirements

- Minimum Android 5.0 (API 21)
- Camera permission granted
- Good lighting conditions
- Full body visible in frame
- Proper distance from camera (2-3 meters recommended)

## Dependencies

- `camera`: For camera streaming
- `google_mlkit_pose_detection`: For pose detection
- `firebase_core`: For Firebase services
- `flutter`: Core Flutter framework

## Future Enhancements

- [ ] Video recording of workouts
- [ ] Workout history and progress tracking
- [ ] Custom exercise templates
- [ ] Leaderboard integration
- [ ] Photo pose comparison
- [ ] Virtual trainer voice feedback
- [ ] Multi-person workout mode
- [ ] Export workout reports
- [ ] Integration with fitness wearables

## Troubleshooting

### Camera Not Starting
- Check camera permissions in app settings
- Restart the app
- Ensure good lighting

### Poor Pose Detection
- Increase distance from camera
- Improve lighting conditions
- Wear contrasting colors
- Keep entire body in frame

### No Rep Detection
- Ensure full range of motion
- Move slowly for better detection
- Check form status messages for guidance
- Verify exercise selection matches movements

### AI Tips Not Generating
- Check internet connection
- Verify Firebase credentials
- Ensure Gemini AI is initialized
- Check Firebase quota limits

## File Structure

```
lib/screens/
├── ai_workout_screen.dart          # Main AI Workout Screen
├── workout_menu_screen.dart        # Updated menu with AI Workout
└── mediapipe_workout_screen.dart   # Legacy workout screen

lib/services/
└── firebase_ai_service.dart        # Firebase AI integration
```

## Code Example: Starting Workout

```dart
// From workout menu
Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const AiWorkoutScreen()),
);

// Or with specific workout type
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => const AiWorkoutScreen(workoutType: 'PUSH_UP'),
  ),
);
```

---

**Last Updated**: February 1, 2026  
**Version**: 1.0  
**Status**: Production Ready
