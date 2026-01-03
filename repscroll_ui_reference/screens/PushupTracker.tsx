import React, { useState, useEffect } from 'react';
import { X, Camera, RefreshCw, Smartphone } from 'lucide-react';
import { Button } from '../components/Button';

interface PushupTrackerProps {
  onComplete: (count: number) => void;
  onCancel: () => void;
  demoMode?: 'CALIBRATING' | 'ACTIVE';
}

export const PushupTracker: React.FC<PushupTrackerProps> = ({ onComplete, onCancel, demoMode }) => {
  const [count, setCount] = useState(0);
  const [isCalibrating, setIsCalibrating] = useState(demoMode !== 'ACTIVE');
  const [status, setStatus] = useState("Place phone on floor leaning against wall");

  // Simulate AI calibration and counting
  useEffect(() => {
    if (demoMode === 'ACTIVE') {
      setStatus("Down...");
      setCount(5); // Start with some reps in demo
      return;
    }

    const calibrationTimer = setTimeout(() => {
      setIsCalibrating(false);
      setStatus("Get into position");
    }, 3000);

    return () => clearTimeout(calibrationTimer);
  }, [demoMode]);

  useEffect(() => {
    if (isCalibrating && demoMode !== 'ACTIVE') return;

    const interval = setInterval(() => {
      if (count < 10) { 
        setStatus("Good form! Down...");
        setTimeout(() => {
             setCount(prev => prev + 1);
             setStatus("Up!");
        }, 1500);
      } else {
        setStatus("Great set!");
      }
    }, 3000);

    return () => clearInterval(interval);
  }, [isCalibrating, count, demoMode]);

  return (
    <div className="h-full w-full bg-black relative flex flex-col overflow-hidden">
      {/* Fake Camera Feed Background */}
      <div className="absolute inset-0 bg-slate-800 flex items-center justify-center overflow-hidden">
        {/* Abstract Grid to represent AI Vision */}
        <div className="absolute inset-0 opacity-20" 
             style={{ 
               backgroundImage: 'linear-gradient(#06b6d4 1px, transparent 1px), linear-gradient(90deg, #06b6d4 1px, transparent 1px)',
               backgroundSize: '40px 40px'
             }} 
        />
        
        {/* Silhouette/Skeleton Placeholder */}
        <div className={`transition-all duration-500 ${isCalibrating ? 'opacity-50 scale-95' : 'opacity-100 scale-100'}`}>
            <svg width="300" height="400" viewBox="0 0 200 300" fill="none" xmlns="http://www.w3.org/2000/svg" className="drop-shadow-[0_0_15px_rgba(6,182,212,0.5)]">
                {/* Head */}
                <circle cx="100" cy="50" r="20" stroke="#06b6d4" strokeWidth="2" fill="rgba(6,182,212,0.1)" />
                {/* Spine */}
                <line x1="100" y1="70" x2="100" y2="180" stroke="#06b6d4" strokeWidth="2" />
                {/* Arms */}
                <line x1="100" y1="80" x2="60" y2="150" stroke="#06b6d4" strokeWidth="2" />
                <line x1="100" y1="80" x2="140" y2="150" stroke="#06b6d4" strokeWidth="2" />
                {/* Legs */}
                <line x1="100" y1="180" x2="70" y2="280" stroke="#06b6d4" strokeWidth="2" />
                <line x1="100" y1="180" x2="130" y2="280" stroke="#06b6d4" strokeWidth="2" />
                
                {/* Keypoints */}
                <circle cx="100" cy="50" r="3" fill="white" />
                <circle cx="100" cy="80" r="3" fill="white" />
                <circle cx="60" cy="150" r="3" fill="white" />
                <circle cx="140" cy="150" r="3" fill="white" />
            </svg>
        </div>
        
        {/* Scanning Line */}
        {isCalibrating && (
             <div className="absolute top-0 left-0 w-full h-1 bg-cyan-400 shadow-[0_0_20px_rgba(6,182,212,1)] animate-[scan_2s_ease-in-out_infinite]" />
        )}
      </div>

      {/* Top Bar */}
      <div className="relative z-10 p-6 flex justify-between items-center bg-gradient-to-b from-black/80 to-transparent">
        <div className="flex items-center gap-2 bg-slate-900/80 px-3 py-1 rounded-full text-xs font-bold text-cyan-400 border border-cyan-500/30">
            <Camera size={14} /> AI TRACKING ACTIVE
        </div>
        <button onClick={onCancel} className="w-10 h-10 rounded-full bg-slate-900/50 backdrop-blur flex items-center justify-center text-white border border-white/10">
          <X size={20} />
        </button>
      </div>

      {/* Status & Instructions */}
      <div className="relative z-10 flex-1 flex flex-col items-center justify-center pointer-events-none">
        {isCalibrating ? (
             <div className="text-center">
                 <Smartphone size={48} className="mx-auto mb-4 text-cyan-400 animate-pulse" />
                 <h2 className="text-2xl font-bold text-white mb-2">Aligning...</h2>
                 <p className="text-slate-300 bg-black/50 px-4 py-2 rounded-lg backdrop-blur">{status}</p>
             </div>
        ) : null}
      </div>

      {/* Bottom Controls */}
      <div className="relative z-10 p-6 pb-12 bg-gradient-to-t from-black via-black/90 to-transparent">
        <div className="flex justify-between items-end mb-6">
            <div>
                <p className="text-slate-400 text-sm font-medium mb-1">Session Reps</p>
                <div className="text-7xl font-black text-white leading-none tracking-tighter">
                    {count}
                </div>
            </div>
            <div className="text-right">
                <p className="text-cyan-400 text-sm font-medium mb-1">Time Earned</p>
                <div className="text-4xl font-bold text-white flex items-baseline justify-end gap-1">
                    +{count * 3}<span className="text-lg text-slate-500 font-normal">min</span>
                </div>
            </div>
        </div>

        <div className="flex gap-4">
             <Button variant="secondary" onClick={() => setCount(0)}>
                <RefreshCw size={20} />
             </Button>
             <Button fullWidth onClick={() => onComplete(count)} disabled={count === 0}>
                Finish Workout
             </Button>
        </div>
      </div>
      
      <style>{`
        @keyframes scan {
            0% { top: 0%; opacity: 0; }
            10% { opacity: 1; }
            90% { opacity: 1; }
            100% { top: 100%; opacity: 0; }
        }
      `}</style>
    </div>
  );
};