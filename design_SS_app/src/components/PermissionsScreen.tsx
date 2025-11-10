import { Camera, Smartphone, TrendingUp, Bell, Battery, Check } from 'lucide-react';
import { Button } from './ui/button';

const permissions = [
  { icon: Camera, title: 'Camera Access', description: 'To count pushups' },
  { icon: Smartphone, title: 'Display Over Apps', description: 'To block Instagram' },
  { icon: TrendingUp, title: 'Usage Access', description: 'Track Instagram usage' },
  { icon: Bell, title: 'Notifications', description: 'Show time remaining' },
  { icon: Battery, title: 'Background Running', description: 'Keep monitoring' },
];

export function PermissionsScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-[#0A0A0A] flex flex-col px-6 py-16">
      <h2 className="text-3xl mb-8 text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
        We Need a Few<br />Permissions
      </h2>
      
      <div className="flex-1 space-y-4 mb-8">
        {permissions.map((perm, idx) => (
          <div 
            key={idx}
            className="bg-[#2A2A2A] rounded-2xl p-5 flex items-center gap-4 shadow-lg"
          >
            <div className="bg-[#00D9FF]/10 p-3 rounded-xl">
              <perm.icon className="w-6 h-6 text-[#00D9FF]" />
            </div>
            <div className="flex-1">
              <div className="text-white mb-1" style={{ fontFamily: 'Raleway', fontWeight: 700 }}>
                {perm.title}
              </div>
              <div className="text-sm text-gray-400" style={{ fontFamily: 'Raleway', fontWeight: 500 }}>
                {perm.description}
              </div>
            </div>
            <div className="bg-[#39FF14] rounded-full p-1">
              <Check className="w-4 h-4 text-black" strokeWidth={3} />
            </div>
          </div>
        ))}
      </div>
      
      <Button 
        className="w-full h-14 bg-[#00D9FF] hover:bg-[#00B8DD] text-black rounded-2xl shadow-lg shadow-[#00D9FF]/30"
        style={{ fontFamily: 'Raleway', fontWeight: 700 }}
      >
        Continue
      </Button>
    </div>
  );
}
