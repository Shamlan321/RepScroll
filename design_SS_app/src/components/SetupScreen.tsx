import { Minus, Plus } from 'lucide-react';
import { Button } from './ui/button';
import { Slider } from './ui/slider';

export function SetupScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-[#0A0A0A] flex flex-col px-6 py-16">
      <h2 className="text-3xl mb-12 text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
        Set Your Daily Limit
      </h2>
      
      <div className="flex-1 flex flex-col items-center justify-center">
        <div className="text-8xl mb-8 text-[#00D9FF]" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
          30
        </div>
        <div className="text-2xl text-gray-400 mb-12" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>
          minutes
        </div>
        
        <div className="w-full mb-16">
          <Slider 
            defaultValue={[30]} 
            max={180} 
            step={5}
            className="w-full"
          />
          <div className="flex justify-between mt-2 text-sm text-gray-500" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>
            <span>0</span>
            <span>180 mins</span>
          </div>
        </div>
        
        <div className="bg-[#2A2A2A] rounded-2xl p-6 w-full shadow-lg">
          <div className="text-gray-400 mb-3 text-center" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>
            Exchange Rate
          </div>
          <div className="flex items-center justify-center gap-4">
            <Button 
              variant="ghost" 
              size="icon"
              className="h-10 w-10 rounded-full bg-[#1A1A1A] hover:bg-[#3A3A3A] text-white"
            >
              <Minus className="w-5 h-5" />
            </Button>
            <div className="text-xl text-white min-w-[200px] text-center" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
              1 pushup = 2 minutes
            </div>
            <Button 
              variant="ghost" 
              size="icon"
              className="h-10 w-10 rounded-full bg-[#1A1A1A] hover:bg-[#3A3A3A] text-white"
            >
              <Plus className="w-5 h-5" />
            </Button>
          </div>
        </div>
      </div>
      
      <Button 
        className="w-full h-14 bg-[#00D9FF] hover:bg-[#00B8DD] text-black rounded-2xl shadow-lg shadow-[#00D9FF]/30"
        style={{ fontFamily: 'Raleway', fontWeight: 700 }}
      >
        Start Using RepScroll
      </Button>
    </div>
  );
}
