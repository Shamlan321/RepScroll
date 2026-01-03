import React, { useState, useEffect } from 'react';
import { ScreenName, UserStats } from './types';
import { Onboarding } from './screens/Onboarding';
import { Dashboard } from './screens/Dashboard';
import { PushupTracker } from './screens/PushupTracker';
import { BlockScreen } from './screens/BlockScreen';
import { Settings } from './screens/Settings';
import { LayoutGrid, Maximize2, X } from 'lucide-react';

const App: React.FC = () => {
  const [screen, setScreen] = useState<ScreenName>(ScreenName.ONBOARDING);
  const [isGalleryMode, setIsGalleryMode] = useState(false);
  
  // App State
  const [stats, setStats] = useState<UserStats>({
    minutesAvailable: 0, 
    totalPushups: 1420,
    streakDays: 5,
    dailyGoal: 50
  });

  // Simulate time draining
  useEffect(() => {
    if (screen === ScreenName.ONBOARDING || screen === ScreenName.PUSHUP_TRACKER || screen === ScreenName.BLOCKED || isGalleryMode) return;

    const interval = setInterval(() => {
      setStats(prev => {
        if (prev.minutesAvailable <= 0) {
           setScreen(ScreenName.BLOCKED);
           return prev;
        }
        return { ...prev, minutesAvailable: prev.minutesAvailable - 1 };
      });
    }, 60000); 

    return () => clearInterval(interval);
  }, [screen, isGalleryMode]);

  useEffect(() => {
     if (screen === ScreenName.DASHBOARD && stats.minutesAvailable <= 0 && !isGalleryMode) {
         setScreen(ScreenName.BLOCKED);
     }
  }, [stats.minutesAvailable, screen, isGalleryMode]);

  const handleOnboardingComplete = () => {
    setStats(prev => ({...prev, minutesAvailable: 15})); 
    setScreen(ScreenName.DASHBOARD);
  };

  const handlePushupsComplete = (count: number) => {
    const earnedMinutes = count * 3;
    setStats(prev => ({
        ...prev,
        totalPushups: prev.totalPushups + count,
        minutesAvailable: prev.minutesAvailable + earnedMinutes
    }));
    setScreen(ScreenName.DASHBOARD);
  };

  const renderScreen = () => {
    switch (screen) {
      case ScreenName.ONBOARDING:
        return <Onboarding onComplete={handleOnboardingComplete} />;
      case ScreenName.DASHBOARD:
        return (
            <Dashboard 
                stats={stats} 
                onNavigate={(s) => setScreen(s === 'SETTINGS' ? ScreenName.SETTINGS : ScreenName.PUSHUP_TRACKER)} 
            />
        );
      case ScreenName.PUSHUP_TRACKER:
        return (
            <PushupTracker 
                onComplete={handlePushupsComplete} 
                onCancel={() => setScreen(stats.minutesAvailable > 0 ? ScreenName.DASHBOARD : ScreenName.BLOCKED)} 
            />
        );
      case ScreenName.BLOCKED:
        return <BlockScreen onUnlock={() => setScreen(ScreenName.PUSHUP_TRACKER)} />;
      case ScreenName.SETTINGS:
        return <Settings onBack={() => setScreen(ScreenName.DASHBOARD)} />;
      default:
        return <Onboarding onComplete={handleOnboardingComplete} />;
    }
  };

  // Gallery View Components
  const PhoneFrame: React.FC<{ label: string; children: React.ReactNode }> = ({ label, children }) => (
    <div className="flex flex-col items-center gap-4">
      <h3 className="text-slate-400 font-mono text-sm uppercase tracking-widest">{label}</h3>
      <div className="w-[320px] h-[640px] bg-slate-950 rounded-[40px] shadow-[0_0_50px_rgba(0,0,0,0.5)] border-[8px] border-slate-900 overflow-hidden relative ring-1 ring-white/10">
        {children}
      </div>
    </div>
  );

  const renderGallery = () => {
    const dummyStats = { minutesAvailable: 45, totalPushups: 2100, streakDays: 12, dailyGoal: 50 };
    return (
      <div className="w-full min-h-screen bg-slate-950 p-12 overflow-y-auto">
        <div className="flex justify-between items-center mb-12">
          <div>
             <h1 className="text-3xl font-bold text-white mb-2">RepScroll UI Kit</h1>
             <p className="text-slate-500">Full application design system and screen flow.</p>
          </div>
          <button 
            onClick={() => setIsGalleryMode(false)}
            className="px-6 py-3 rounded-xl bg-slate-800 text-white font-medium hover:bg-slate-700 transition-colors flex items-center gap-2"
          >
            <X size={20} /> Close Gallery
          </button>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-16 justify-items-center">
          <PhoneFrame label="01. Splash / Welcome">
            <Onboarding forceStep={1} onComplete={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="02. Usage Stats">
            <Onboarding forceStep={2} onComplete={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="03. Goal Setting">
            <Onboarding forceStep={3} onComplete={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="04. Permissions">
            <Onboarding forceStep={4} onComplete={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="05. App Selection">
            <Onboarding forceStep={5} onComplete={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="06. Dashboard">
            <Dashboard stats={dummyStats} onNavigate={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="07. Pushup Tracker (Active)">
            <PushupTracker demoMode="ACTIVE" onComplete={() => {}} onCancel={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="08. Time's Up / Blocked">
            <BlockScreen onUnlock={() => {}} />
          </PhoneFrame>
          <PhoneFrame label="09. Settings">
            <Settings onBack={() => {}} />
          </PhoneFrame>
        </div>
      </div>
    );
  };

  if (isGalleryMode) {
    return renderGallery();
  }

  return (
    <div className="w-full h-full bg-black flex justify-center">
        {/* Container to simulate mobile frame on desktop */}
        <div className="w-full max-w-md h-full bg-slate-950 shadow-2xl overflow-hidden relative">
            {renderScreen()}
        </div>

        {/* Floating Action Button for Gallery View */}
        <button 
          onClick={() => setIsGalleryMode(true)}
          className="fixed bottom-8 right-8 px-6 py-4 bg-gradient-to-r from-purple-600 to-indigo-600 text-white rounded-full font-bold shadow-[0_10px_30px_rgba(99,102,241,0.5)] hover:scale-105 transition-all flex items-center gap-3 z-50 border border-white/20"
        >
          <LayoutGrid size={20} />
          View All Screens
        </button>
    </div>
  );
};

export default App;