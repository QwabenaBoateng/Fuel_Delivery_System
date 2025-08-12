# Flutter Onboarding Screen with Video Background

This Flutter project demonstrates how to create a beautiful onboarding screen with a video playing in the background.

## Features

- **Video Background**: Smooth video playback using the `video_player` and `chewie` packages
- **Multi-page Onboarding**: Swipeable pages with different content
- **Modern UI**: Clean design with overlays for better text readability
- **Navigation**: Skip button and page indicators
- **Responsive**: Works on different screen sizes

## Setup

1. **Install Dependencies**:
   ```bash
   flutter pub get
   ```

2. **Add Video Files** (Optional):
   - Place your video files in the `assets/videos/` directory
   - Update the video path in `lib/onboarding_screen.dart`:
   ```dart
   _videoPlayerController = VideoPlayerController.asset('assets/videos/your_video.mp4');
   ```

3. **Run the App**:
   ```bash
   flutter run
   ```

## Current Implementation

The app currently uses a sample network video for demonstration. To use your own video:

1. Add your video file to `assets/videos/`
2. Update the `_initializeVideo()` method in `lib/onboarding_screen.dart`
3. Change from network to asset:
   ```dart
   _videoPlayerController = VideoPlayerController.asset('assets/videos/your_video.mp4');
   ```

## Customization

### Onboarding Pages
Edit the `_pages` list in `lib/onboarding_screen.dart` to customize:
- Page titles
- Descriptions
- Icons

### Styling
Modify colors, fonts, and layouts in the respective build methods:
- `_buildPage()` for page content styling
- `_buildBottomNavigation()` for navigation styling

### Video Settings
Adjust video playback settings in the `ChewieController`:
- `autoPlay`: Start video automatically
- `looping`: Loop the video
- `showControls`: Show/hide video controls
- `fit`: Video fitting mode

## Dependencies

- `video_player`: ^2.8.2 - Core video playback functionality
- `chewie`: ^1.7.4 - Enhanced video player with better UI controls

## File Structure

```
lib/
├── main.dart              # App entry point with routing
├── onboarding_screen.dart # Main onboarding screen with video
└── home_screen.dart       # Simple home screen after onboarding

assets/
├── videos/               # Place your video files here
└── images/               # Place your image assets here
```

## Notes

- The video background uses a gradient overlay to ensure text readability
- The onboarding screen is set as the initial route
- Users can skip the onboarding or navigate through all pages
- The video loops continuously in the background
