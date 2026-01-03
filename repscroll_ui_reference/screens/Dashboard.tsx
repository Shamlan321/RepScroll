import React from 'react';
import { Settings, Zap, Clock, Trophy, ChevronRight, BarChart3, Lock } from 'lucide-react';
import { BarChart, Bar, XAxis, Tooltip, ResponsiveContainer, Cell } from 'recharts';
import { Button } from '../components/Button';
import { UserStats } from '../types';

interface DashboardProps {
  stats: UserStats;
  onNavigate: (screen: 'SETTINGS' | 'PUSHUP_TRACKER') => void;
}

const data = [
  { name: 'M', pushups: 40 },
  { name: 'T', pushups: 30 },
  { name: 'W', pushups: 20 },
  { name: 'T', pushups: 65 },
  { name: 'F', pushups: 45 },
  { name: 'S', pushups: 80 },
  { name: 'S', pushups: 50 },
];

export const Dashboard: React.FC<DashboardProps> = ({ stats, onNavigate }) => {
  return (
    <div className="h-screen w-full bg-slate-950 overflow-y-auto no-scrollbar pb-24 relative">
      {/* Background Gradient */}
      <div className="absolute top-0 left-0 w-full h-[50vh] bg-gradient-to-b from-indigo-950 via-slate-900 to-slate-950 z-0 pointer-events-none" />

      {/* Header */}
      <div className="relative z-10 p-6 flex justify-between items-center">
        <div className="flex items-center gap-2 bg-orange-500/10 px-3 py-1.5 rounded-full border border-orange-500/20">
          <Zap size={16} className="text-orange-500 fill-orange-500" />
          <span className="text-orange-400 font-bold text-sm">{stats.streakDays} Day Streak</span>
        </div>
        <button 
          onClick={() => onNavigate('SETTINGS')}
          className="w-10 h-10 rounded-full bg-slate-800/50 backdrop-blur border border-white/10 flex items-center justify-center hover:bg-slate-700 transition-colors"
        >
          <Settings size={20} className="text-slate-300" />
        </button>
      </div>

      {/* Main Stats Card */}
      <div className="relative z-10 px-6 mt-2">
        <div className="glass-panel rounded-3xl p-8 text-center relative overflow-hidden group">
          <div className="absolute top-0 left-0 w-full h-1 bg-gradient-to-r from-cyan-500 via-blue-500 to-cyan-500" />
          
          <h2 className="text-slate-400 text-sm font-medium uppercase tracking-wider mb-4">Available Screen Time</h2>
          
          <div className="relative inline-block">
            <div className="text-6xl font-black text-white tracking-tight mb-1 drop-shadow-lg">
              {Math.floor(stats.minutesAvailable / 60)}<span className="text-4xl text-slate-500">:</span>{(stats.minutesAvailable % 60).toString().padStart(2, '0')}
            </div>
            {stats.minutesAvailable < 10 && (
              <div className="absolute -right-4 -top-2 w-3 h-3 bg-red-500 rounded-full animate-ping" />
            )}
          </div>
          <p className="text-slate-400 text-sm mb-8">Minutes remaining</p>

          <Button 
            onClick={() => onNavigate('PUSHUP_TRACKER')}
            fullWidth 
            className="group-hover:scale-[1.02] transition-transform"
          >
            Earn More Time <ChevronRight size={18} />
          </Button>
        </div>
      </div>

      {/* Stats Grid */}
      <div className="relative z-10 px-6 mt-6 grid grid-cols-2 gap-4">
        <div className="bg-slate-900/50 border border-slate-800 rounded-2xl p-4">
          <div className="flex items-center gap-2 mb-2 text-purple-400">
            <Trophy size={18} />
            <span className="text-xs font-bold uppercase">Total Reps</span>
          </div>
          <p className="text-2xl font-bold text-white">{stats.totalPushups}</p>
          <p className="text-xs text-slate-500">All time pushups</p>
        </div>
        <div className="bg-slate-900/50 border border-slate-800 rounded-2xl p-4">
          <div className="flex items-center gap-2 mb-2 text-green-400">
            <Clock size={18} />
            <span className="text-xs font-bold uppercase">Saved</span>
          </div>
          <p className="text-2xl font-bold text-white">12.5h</p>
          <p className="text-xs text-slate-500">Life reclaimed</p>
        </div>
      </div>

      {/* Chart */}
      <div className="relative z-10 px-6 mt-6">
        <div className="bg-slate-900/50 border border-slate-800 rounded-2xl p-6">
          <div className="flex justify-between items-center mb-6">
            <h3 className="font-bold text-lg flex items-center gap-2">
              <BarChart3 size={20} className="text-cyan-500" />
              Activity
            </h3>
            <span className="text-xs text-slate-500">Last 7 Days</span>
          </div>
          <div className="h-48 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={data}>
                <XAxis 
                  dataKey="name" 
                  axisLine={false} 
                  tickLine={false} 
                  tick={{ fill: '#64748b', fontSize: 12 }} 
                />
                <Tooltip 
                  cursor={{ fill: 'rgba(255,255,255,0.05)' }}
                  contentStyle={{ backgroundColor: '#1e293b', border: 'none', borderRadius: '8px', color: '#fff' }}
                />
                <Bar dataKey="pushups" radius={[4, 4, 0, 0]}>
                  {data.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={index === 5 ? '#06b6d4' : '#334155'} />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* Blocked Apps Mini List */}
      <div className="relative z-10 px-6 mt-6">
        <h3 className="font-bold text-lg mb-4 text-slate-300">Protected Apps</h3>
        <div className="flex gap-4 overflow-x-auto no-scrollbar pb-4">
          {['instagram', 'tiktok', 'youtube', 'twitter'].map((app) => (
            <div key={app} className="flex-shrink-0 w-16 h-16 bg-slate-800 rounded-2xl flex items-center justify-center border border-slate-700 relative">
              <Lock size={20} className="text-slate-500" />
              <div className="absolute top-1 right-1 w-2 h-2 bg-green-500 rounded-full border border-slate-800" />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};