# FitScroll - Fitness-Gated Social Media App

## Overview

FitScroll is a gamified screen time management application that transforms Instagram usage into a fitness-positive activity. Users must perform pushups to earn screen time, creating a direct "exercise for entertainment" exchange.

## Architecture

### Core Components

**1. Time Bank System**
- Manages user's Instagram time balance (stored in minutes)
- Default exchange rate: 1 pushup = 3 minutes
- Configurable daily limits with automatic resets
- Real-time balance updates via streams

**2. Pushup Detection Engine**
- Google ML Kit Pose Detection for accurate form recognition
- Real-time camera analysis with 15+ FPS performance
- Advanced state machine: 'up' → 'down' → 'up' transitions
- Anti-gaming measures: 800ms minimum rep intervals, posture validation
- Visual pose skeleton overlay for user feedback

**3. App Monitoring & Blocking**
- Background service monitoring Instagram usage
- Android Overlay Service for full-screen blocking when time expires
- Smart foreground detection with automatic overlay hiding
- Seamless app integration with activity crossing

**4. Statistics & Gamification**
- Comprehensive tracking: daily/weekly/lifetime stats
- Streak systems with achievement unlocks (8 different achievements)
- Historical data with 60-day rolling window
- Visual charts and progress indicators

### Technical Stack

- **Framework**: Flutter 3.24+ with Dart 3.0+
- **Platform**: Android (API 26+)
- **ML**: Google ML Kit Pose Detection for pushup recognition
- **Storage**: SharedPreferences for local data persistence
- **State Management**: Provider pattern
- **Background Services**: FlutterForegroundTask + Android Services

### Key Features

#### 1. Intelligent Pushup Detection
- Live camera feed with real-time pose analysis
- Dual-arm angle calculation for accuracy
- Posture validation (hip/shoulder leveling)
- Smoothing algorithms to prevent jitter
- Haptic feedback and visual confirmations

#### 2. Time Earned = Fitness Equity
- Configurable exchange rates (1-5 minutes per pushup)
- Real-time credit to time bank
- Persistent notifications showing balance
- Automatic daily resets with configurable timing

#### 3. Smart Social Media Blocking
- Foreground monitoring every 1 second
- Full-screen overlay when time expires
- Graceful app navigation to exercise screen
- "Come back tomorrow" option to exit Instagram

#### 4. Comprehensive Analytics
- Daily statistics: pushups done, time earned/used
- Streak tracking with best/current streak
- Achievement system: 7-day streak, 100 pushups, speed challenges
- 60-day historical data with weekly charts

#### 5. User Experience Polish
- Dark theme with animated nebula backgrounds
- Smooth transitions and haptic feedback
- Responsive UI adapting to screen sizes
- Comprehensive onboarding and permission management

### Data Models

- **DailyStats**: Daily pushups, time earned/used, date
- **LifetimeStats**: Total pushups, time earned, best streak, max session
- **AchievementStatus**: Unlocked achievements with timestamps
- **Settings**: Configurable limits, rates, preferences, notifications

### App Flow

1. **Onboarding**: Permissions → Initial setup → Dashboard
2. **Dashboard**: View balance, stats, quick actions
3. **Exercise**: Camera pushup tracking → Immediate time credit
4. **Instagram Usage**: Background monitoring → Auto-blocking when expired
5. **Settings**: Configure limits, rates, notifications, goals

### Security & Performance

- **Permissions**: Strictly required permissions only (camera, overlay, usage stats)
- **Battery**: Optimized foreground service with minimal impact
- **Data**: All data stored locally, no external transmission
- **Privacy**: No personal data collection beyond app usage stats

### Development Notes

**Notable Design Decisions:**
- Pushups counted but only saved when user completes session (prevents double-counting)
- Overlay service monitors app state and auto-hides when user leaves blocked app
- Time bank resets are boundary-aware (configurable reset times vs calendar days)
- Pose detection uses both arms for reliability but finds best fit if landmarks missing

**Current Implementation Notes:**
- Instagram-focused MVP (easily extensible to other social media)
- ML Kit implementation supports only Instagram for launch
- Android-only with iOS compatibility considerations
- Local storage only (cloud sync could be added)

This analysis completes the systematic review of the FitScroll app architecture and functionality initiated through the provided task context.
