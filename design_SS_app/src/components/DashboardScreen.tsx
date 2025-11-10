import { Menu, Settings, Dumbbell, Timer, Check } from 'lucide-react';
import { Button } from './ui/button';

export function DashboardScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-[#0A0A0A] flex flex-col px-6 py-12">
      {/* Header */}
      <div className="flex items-center justify-between mb-12">
        <Button variant="ghost" size="icon" className="text-white">
          <Menu className="w-6 h-6" />
        </Button>
        <Button variant="ghost" size="icon" className="text-white">
          <Settings className="w-6 h-6" />
        </Button>
      </div>
      
      {/* Progress Ring */}
      <div className="flex items-center justify-center mb-12">
        <div className="relative w-[200px] h-[200px]">
          {/* Background ring */}
          <svg className="absolute inset-0 w-full h-full -rotate-90">
            <circle
              cx="100"
              cy="100"
              r="85"
              stroke="#2A2A2A"
              strokeWidth="16"
              fill="none"
            />
            {/* Progress ring */}
            <circle
              cx="100"
              cy="100"
              r="85"
              stroke="url(#gradient)"
              strokeWidth="16"
              fill="none"
              strokeDasharray={534}
              strokeDashoffset={134}
              strokeLinecap="round"
              className="drop-shadow-[0_0_20px_rgba(0,217,255,0.5)]"
            />
            <defs>
              <linearGradient id="gradient" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stopColor="#00D9FF" />
                <stop offset="100%" stopColor="#0080FF" />
              </linearGradient>
            </defs>
          </svg>
          
          {/* Center text */}
          <div className="absolute inset-0 flex flex-col items-center justify-center">
            <div className="text-5xl text-white mb-1" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>25</div>
            <div className="text-gray-400" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>minutes</div>
          </div>
        </div>
      </div>
      
      {/* Stats Cards */}
      <div className="grid grid-cols-2 gap-4 mb-8">
        <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg">
          <div className="bg-[#00D9FF]/10 p-2 rounded-xl w-fit mb-3">
            <Dumbbell className="w-5 h-5 text-[#00D9FF]" />
          </div>
          <div className="text-4xl text-white mb-1" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>15</div>
          <div className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Pushups</div>
        </div>
        
        <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg">
          <div className="bg-[#39FF14]/10 p-2 rounded-xl w-fit mb-3">
            <Timer className="w-5 h-5 text-[#39FF14]" />
          </div>
          <div className="text-4xl text-[#39FF14] mb-1" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>30m</div>
          <div className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Earned</div>
        </div>
      </div>
      
      {/* CTA Button */}
      <Button 
        className="w-full h-16 bg-[#00D9FF] hover:bg-[#00B8DD] text-black rounded-2xl shadow-lg shadow-[#00D9FF]/30 mb-6 gap-3"
        style={{ fontFamily: 'Raleway', fontWeight: 700 }}
      >
        <Dumbbell className="w-6 h-6" />
        <span className="text-lg">DO PUSHUPS NOW</span>
      </Button>
      
      {/* Status Badge */}
      <div className="bg-[#39FF14]/10 border-2 border-[#39FF14] rounded-2xl p-4 flex items-center gap-3">
        <div className="bg-[#39FF14] rounded-full p-1">
          <Check className="w-4 h-4 text-black" strokeWidth={3} />
        </div>
        <div className="text-[#39FF14]" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
          Instagram Available (25 mins left)
        </div>
      </div>
    </div>
  );
}
