import { ArrowLeft, Check } from 'lucide-react';
import { Button } from './ui/button';
import { Slider } from './ui/slider';

export function SettingsScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-[#0A0A0A] flex flex-col px-6 py-12 overflow-y-auto">
      {/* Header */}
      <div className="flex items-center gap-4 mb-8">
        <Button variant="ghost" size="icon" className="text-white">
          <ArrowLeft className="w-6 h-6" />
        </Button>
        <h2 className="text-3xl text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
          Settings
        </h2>
      </div>
      
      <div className="space-y-8">
        {/* Instagram Time Section */}
        <div>
          <h3 className="text-gray-400 mb-4" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
            Instagram Time
          </h3>
          <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg space-y-4">
            <div>
              <div className="text-white mb-2" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>Daily Limit</div>
              <Slider defaultValue={[30]} max={180} step={5} className="mb-2" />
              <div className="text-[#00D9FF] text-sm" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>30 minutes</div>
            </div>
            <div className="border-t border-[#1A1A1A] pt-4">
              <div className="text-white mb-2" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>Exchange Rate</div>
              <div className="text-[#00D9FF]" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>1 pushup = 2 minutes</div>
            </div>
          </div>
        </div>
        
        {/* Statistics Section */}
        <div>
          <h3 className="text-gray-400 mb-4" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
            Statistics
          </h3>
          <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg space-y-3">
            <div className="flex justify-between">
              <span className="text-gray-400" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Time Remaining</span>
              <span className="text-white" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>25m</span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-400" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Pushups Today</span>
              <span className="text-white" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>15</span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-400" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Time Earned</span>
              <span className="text-white" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>30m</span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-400" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Time Used</span>
              <span className="text-white" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>5m</span>
            </div>
            <Button 
              variant="outline"
              className="w-full mt-2 border-[#3A3A3A] bg-transparent hover:bg-[#3A3A3A] text-gray-400 rounded-xl"
              style={{ fontFamily: 'Raleway', fontWeight: 700 }}
            >
              Reset Stats
            </Button>
          </div>
        </div>
        
        {/* Permissions Section */}
        <div>
          <h3 className="text-gray-400 mb-4" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
            Permissions
          </h3>
          <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg space-y-3">
            {['Camera Access', 'Display Over Apps', 'Usage Access', 'Notifications', 'Background Running'].map((perm, idx) => (
              <div key={idx} className="flex items-center justify-between">
                <span className="text-white" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>{perm}</span>
                <div className="bg-[#39FF14] rounded-full p-0.5">
                  <Check className="w-3 h-3 text-black" strokeWidth={3} />
                </div>
              </div>
            ))}
            <Button 
              variant="outline"
              className="w-full mt-2 border-[#00D9FF] bg-transparent hover:bg-[#00D9FF]/10 text-[#00D9FF] rounded-xl"
              style={{ fontFamily: 'Raleway', fontWeight: 700 }}
            >
              Recheck Permissions
            </Button>
          </div>
        </div>
        
        {/* About Section */}
        <div>
          <h3 className="text-gray-400 mb-4" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
            About
          </h3>
          <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg space-y-3">
            <div className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Version 1.0.0</div>
            <div className="flex gap-4">
              <button className="text-[#00D9FF] text-sm" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>Terms of Service</button>
              <button className="text-[#00D9FF] text-sm" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>Privacy Policy</button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
