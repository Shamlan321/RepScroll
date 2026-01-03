import React from 'react';
import { Lock, Timer, Dumbbell } from 'lucide-react';
import { Button } from '../components/Button';

interface BlockScreenProps {
  onUnlock: () => void;
}

export const BlockScreen: React.FC<BlockScreenProps> = ({ onUnlock }) => {
  return (
    <div className="h-screen w-full bg-slate-950 flex flex-col items-center justify-center p-6 relative overflow-hidden">
      {/* Background Effects */}
      <div className="absolute inset-0 bg-[radial-gradient(circle_at_center,_var(--tw-gradient-stops))] from-red-900/20 via-slate-950 to-slate-950" />
      <div className="absolute top-0 w-full h-1 bg-gradient-to-r from-transparent via-red-500 to-transparent shadow-[0_0_20px_rgba(239,68,68,0.5)]" />

      <div className="relative z-10 flex flex-col items-center text-center max-w-md">
        <div className="w-24 h-24 bg-slate-900 rounded-full flex items-center justify-center mb-8 border-4 border-red-500/20 shadow-[0_0_50px_rgba(239,68,68,0.2)]">
          <Lock size={40} className="text-red-500" />
        </div>

        <h1 className="text-4xl font-bold text-white mb-2">Time's Up</h1>
        <p className="text-slate-400 mb-8 text-lg">
          You've used your allocated screen time. Want to scroll more? Earn it.
        </p>

        <div className="bg-slate-900/80 backdrop-blur border border-slate-800 rounded-2xl p-6 w-full mb-8">
          <div className="flex items-center justify-between mb-4 pb-4 border-b border-slate-800">
            <span className="text-slate-400">Cost to Unlock</span>
            <span className="text-white font-bold">10 Pushups</span>
          </div>
          <div className="flex items-center justify-between">
            <span className="text-slate-400">Time Reward</span>
            <span className="text-cyan-400 font-bold">+30 Minutes</span>
          </div>
        </div>

        <Button fullWidth onClick={onUnlock}>
          <Dumbbell size={20} /> Start Exercise
        </Button>
        
        <button className="mt-6 text-slate-600 text-sm font-medium hover:text-slate-400 transition-colors">
          Emergency Bypass (kills streak)
        </button>
      </div>
    </div>
  );
};