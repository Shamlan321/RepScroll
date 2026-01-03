import React, { useState } from 'react';
import { ArrowRight, Smartphone, Activity, Lock, CheckCircle2, Shield } from 'lucide-react';
import { Button } from '../components/Button';
import { PermissionRow } from '../components/PermissionRow';

interface OnboardingProps {
  onComplete: () => void;
  forceStep?: number;
}

export const Onboarding: React.FC<OnboardingProps> = ({ onComplete, forceStep }) => {
  const [internalStep, setInternalStep] = useState(1);
  const [currentUsage, setCurrentUsage] = useState(5);
  const [targetUsage, setTargetUsage] = useState(2);
  const [permissions, setPermissions] = useState({
    camera: false,
    displayOverApps: false,
    usage: false,
    notifications: false
  });
  const [selectedApps, setSelectedApps] = useState<string[]>([]);

  // If forceStep is provided, use it. Otherwise use internal state.
  const step = forceStep ?? internalStep;
  const setStep = (s: number) => !forceStep && setInternalStep(s);

  const togglePermission = (key: keyof typeof permissions) => {
    setPermissions(prev => ({ ...prev, [key]: !prev[key] }));
  };

  const toggleApp = (app: string) => {
    if (selectedApps.includes(app)) {
      setSelectedApps(selectedApps.filter(a => a !== app));
    } else {
      setSelectedApps([...selectedApps, app]);
    }
  };

  const dummyApps = [
    { id: 'instagram', name: 'Instagram', color: 'bg-pink-600' },
    { id: 'tiktok', name: 'TikTok', color: 'bg-black' },
    { id: 'youtube', name: 'YouTube', color: 'bg-red-600' },
    { id: 'twitter', name: 'X', color: 'bg-slate-900' },
    { id: 'facebook', name: 'Facebook', color: 'bg-blue-600' },
    { id: 'snapchat', name: 'Snapchat', color: 'bg-yellow-400 text-black' },
  ];

  const renderStep = () => {
    switch(step) {
      case 1:
        return (
          <div className="flex flex-col h-full justify-center items-center text-center p-6 animate-fade-in">
            <div className="w-24 h-24 bg-gradient-to-tr from-cyan-500 to-blue-600 rounded-3xl flex items-center justify-center mb-8 shadow-[0_0_40px_rgba(6,182,212,0.4)]">
              <Activity size={48} className="text-white" />
            </div>
            <h1 className="text-4xl font-bold mb-4 bg-clip-text text-transparent bg-gradient-to-r from-white to-slate-400">
              RepScroll
            </h1>
            <p className="text-xl font-medium text-cyan-400 mb-2 neon-text">PushUp to Scroll Down</p>
            <p className="text-slate-400 mb-12 max-w-xs">
              Stop doomscrolling. Start earning your screen time with sweat.
            </p>
            <Button fullWidth onClick={() => setStep(2)}>
              Get Started <ArrowRight size={20} />
            </Button>
          </div>
        );
      case 2:
        return (
          <div className="flex flex-col h-full p-6 pt-12 animate-fade-in">
            <h2 className="text-3xl font-bold mb-2">Reality Check</h2>
            <p className="text-slate-400 mb-12">How many hours do you spend on your phone daily?</p>
            
            <div className="flex-1 flex flex-col justify-center items-center">
              <div className="text-6xl font-bold mb-4 text-white">
                {currentUsage}<span className="text-2xl text-slate-500 font-normal">hrs</span>
              </div>
              <input 
                type="range" 
                min="1" 
                max="12" 
                value={currentUsage} 
                onChange={(e) => setCurrentUsage(parseInt(e.target.value))}
                className="w-full h-2 bg-slate-700 rounded-lg appearance-none cursor-pointer accent-cyan-500"
              />
              <p className="mt-8 text-center text-slate-500 text-sm">
                That's roughly <span className="text-red-400 font-bold">{Math.round(currentUsage * 365 / 24)} days</span> of your life every year.
              </p>
            </div>

            <Button fullWidth onClick={() => setStep(3)}>Continue</Button>
          </div>
        );
      case 3:
        return (
          <div className="flex flex-col h-full p-6 pt-12 animate-fade-in">
            <h2 className="text-3xl font-bold mb-2">Set Your Goal</h2>
            <p className="text-slate-400 mb-12">How much time do you *want* to spend?</p>
            
            <div className="flex-1 flex flex-col justify-center items-center">
              <div className="text-6xl font-bold mb-4 text-cyan-400 neon-text">
                {targetUsage}<span className="text-2xl text-cyan-500/50 font-normal">hrs</span>
              </div>
              <input 
                type="range" 
                min="0" 
                max={currentUsage} 
                value={targetUsage} 
                onChange={(e) => setTargetUsage(parseInt(e.target.value))}
                className="w-full h-2 bg-slate-700 rounded-lg appearance-none cursor-pointer accent-cyan-500"
              />
               <p className="mt-8 text-center text-slate-500 text-sm">
                You'll save <span className="text-green-400 font-bold">{currentUsage - targetUsage} hours</span> daily for real life.
              </p>
            </div>

            <Button fullWidth onClick={() => setStep(4)}>Set Goal</Button>
          </div>
        );
      case 4:
        return (
          <div className="flex flex-col h-full p-6 pt-12 animate-fade-in">
             <div className="mb-8">
              <h2 className="text-3xl font-bold mb-2">Power Up</h2>
              <p className="text-slate-400">We need these permissions to keep you honest.</p>
             </div>
            
            <div className="flex-1 flex flex-col gap-3 overflow-y-auto no-scrollbar mb-4">
              <PermissionRow 
                title="Camera Access" 
                description="To track your pushups using AI."
                granted={forceStep ? true : permissions.camera}
                onToggle={() => togglePermission('camera')}
              />
              <PermissionRow 
                title="Display Over Apps" 
                description="To show the 'Time's Up' shield."
                granted={forceStep ? true : permissions.displayOverApps}
                onToggle={() => togglePermission('displayOverApps')}
              />
              <PermissionRow 
                title="Usage Access" 
                description="To measure your screen time."
                granted={forceStep ? true : permissions.usage}
                onToggle={() => togglePermission('usage')}
              />
              <PermissionRow 
                title="Notifications" 
                description="For streak alerts and motivation."
                granted={forceStep ? true : permissions.notifications}
                onToggle={() => togglePermission('notifications')}
              />
            </div>

            <Button 
              fullWidth 
              onClick={() => setStep(5)}
              disabled={!forceStep && !Object.values(permissions).every(Boolean)}
            >
              Grant & Continue
            </Button>
          </div>
        );
      case 5:
        return (
          <div className="flex flex-col h-full p-6 pt-12 animate-fade-in">
             <div className="mb-6">
              <h2 className="text-3xl font-bold mb-2">Block List</h2>
              <p className="text-slate-400">Select the apps that steal your time.</p>
             </div>
            
            <div className="flex-1 grid grid-cols-3 gap-4 content-start overflow-y-auto no-scrollbar mb-4">
              {dummyApps.map((app, idx) => (
                <div 
                  key={app.id}
                  onClick={() => toggleApp(app.id)}
                  className={`aspect-square rounded-2xl flex flex-col items-center justify-center cursor-pointer transition-all border-2 ${
                    (forceStep && idx < 3) || selectedApps.includes(app.id)
                      ? 'bg-slate-800 border-cyan-500' 
                      : 'bg-slate-900 border-transparent opacity-50'
                  }`}
                >
                  <div className={`w-10 h-10 rounded-full mb-2 ${app.color} flex items-center justify-center`}>
                    {((forceStep && idx < 3) || selectedApps.includes(app.id)) && <Lock size={16} className="text-white" />}
                  </div>
                  <span className="text-xs font-medium">{app.name}</span>
                </div>
              ))}
            </div>

            <Button 
              fullWidth 
              onClick={onComplete}
              disabled={!forceStep && selectedApps.length === 0}
            >
              Finish Setup
            </Button>
          </div>
        );
    }
  };

  return (
    <div className="h-full w-full bg-slate-950 text-white relative overflow-hidden flex flex-col">
      {/* Background blobs */}
      <div className="absolute top-[-10%] left-[-10%] w-[50%] h-[40%] bg-blue-900/20 rounded-full blur-[80px]" />
      <div className="absolute bottom-[-10%] right-[-10%] w-[50%] h-[40%] bg-cyan-900/20 rounded-full blur-[80px]" />
      
      {renderStep()}
    </div>
  );
};