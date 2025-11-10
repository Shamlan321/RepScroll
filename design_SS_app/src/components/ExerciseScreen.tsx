import { X } from 'lucide-react';
import { Button } from './ui/button';

export function ExerciseScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-[#1A1A1A] relative flex flex-col">
      {/* Camera View Placeholder */}
      <div className="absolute inset-0 bg-gradient-to-b from-black/60 via-transparent to-black/80" />
      
      {/* Top Section */}
      <div className="relative z-10 px-6 pt-12">
        <Button 
          variant="ghost" 
          size="icon" 
          className="text-white bg-black/30 rounded-full mb-8"
        >
          <X className="w-6 h-6" />
        </Button>
        
        <div className="flex flex-col items-center">
          <div className="text-[120px] leading-none text-white mb-2" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
            15
          </div>
          <div className="text-2xl text-gray-300 mb-4" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
            PUSHUPS
          </div>
          <div className="bg-[#39FF14] px-6 py-2 rounded-full">
            <span className="text-black" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
              15 reps = 30 minutes
            </span>
          </div>
        </div>
      </div>
      
      {/* Bottom Section */}
      <div className="relative z-10 mt-auto px-6 pb-12 flex flex-col items-center gap-6">
        {/* Position Indicator */}
        <div className="bg-[#FF9500] px-8 py-3 rounded-full shadow-lg shadow-[#FF9500]/40">
          <span className="text-black text-xl" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
            UP
          </span>
        </div>
        
        {/* Done Button */}
        <Button 
          className="w-full h-14 bg-[#00D9FF] hover:bg-[#00B8DD] text-black rounded-2xl shadow-lg shadow-[#00D9FF]/30"
          style={{ fontFamily: 'Raleway', fontWeight: 700 }}
        >
          DONE
        </Button>
      </div>
    </div>
  );
}
