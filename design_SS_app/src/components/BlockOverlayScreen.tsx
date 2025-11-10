import { Lock, Dumbbell } from 'lucide-react';
import { Button } from './ui/button';

export function BlockOverlayScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-[#0A0A0A] flex flex-col items-center justify-between px-6 py-16">
      <div className="flex-1 flex flex-col items-center justify-center">
        {/* Lock Icon */}
        <div className="relative mb-8">
          <div className="absolute inset-0 bg-[#FF4444] blur-3xl opacity-40 rounded-full" />
          <div className="bg-[#FF4444]/20 p-8 rounded-3xl relative">
            <Lock className="w-24 h-24 text-[#FF4444]" strokeWidth={2} />
          </div>
        </div>
        
        {/* Title */}
        <h2 className="text-4xl mb-4 text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
          Time's Up!
        </h2>
        
        {/* Message */}
        <p className="text-gray-400 text-center text-lg mb-12 max-w-[280px]" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>
          You've used all your Instagram time
        </p>
        
        {/* Buttons */}
        <div className="w-full space-y-4 mb-8">
          <Button 
            className="w-full h-16 bg-[#00D9FF] hover:bg-[#00B8DD] text-black rounded-2xl shadow-lg shadow-[#00D9FF]/30 gap-3"
            style={{ fontFamily: 'Raleway', fontWeight: 700 }}
          >
            <Dumbbell className="w-6 h-6" />
            <div className="flex flex-col items-start">
              <span className="text-lg">DO PUSHUPS TO UNLOCK</span>
              <span className="text-xs opacity-70">Earn Time Now</span>
            </div>
          </Button>
          
          <Button 
            variant="outline"
            className="w-full h-14 border-2 border-[#2A2A2A] bg-transparent hover:bg-[#2A2A2A] text-gray-400 rounded-2xl"
            style={{ fontFamily: 'Raleway', fontWeight: 700 }}
          >
            <div className="flex flex-col items-center">
              <span>COME BACK TOMORROW</span>
              <span className="text-xs opacity-70">Resets at Midnight</span>
            </div>
          </Button>
        </div>
      </div>
      
      {/* Bottom Message */}
      <div className="bg-[#2A2A2A] rounded-2xl p-4 w-full shadow-lg">
        <p className="text-center text-gray-300 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>
          Today you earned: 💪 15 pushups = ⏱️ 30 mins | Great work! 🎉
        </p>
      </div>
    </div>
  );
}
