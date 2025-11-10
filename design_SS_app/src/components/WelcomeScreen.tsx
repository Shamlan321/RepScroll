import { Dumbbell } from 'lucide-react';
import { Button } from './ui/button';

export function WelcomeScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-gradient-to-b from-[#0A0A0A] via-[#0A0A0A] to-[#003344] flex flex-col items-center justify-between px-8 py-16">
      <div className="flex-1 flex flex-col items-center justify-center">
        <div className="mb-8 relative">
          <div className="absolute inset-0 bg-[#00D9FF] blur-3xl opacity-30 rounded-full" />
          <Dumbbell className="w-24 h-24 text-[#00D9FF] relative" strokeWidth={2.5} />
        </div>
        <h1 className="text-6xl mb-6 text-white tracking-tight" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
          RepScroll
        </h1>
        <p className="text-xl text-gray-400 text-center max-w-[280px]" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>
          Earn Your Scroll.<br />One Rep at a Time.
        </p>
      </div>
      
      <Button 
        className="w-full h-14 bg-[#00D9FF] hover:bg-[#00B8DD] text-black rounded-2xl shadow-lg shadow-[#00D9FF]/30 transition-all"
        style={{ fontFamily: 'Raleway', fontWeight: 700 }}
      >
        Get Started
      </Button>
    </div>
  );
}
