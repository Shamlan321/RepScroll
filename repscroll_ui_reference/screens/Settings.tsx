import React from 'react';
import { ArrowLeft, Bell, Smartphone, Shield, AlertCircle, Info, ChevronRight, User } from 'lucide-react';

interface SettingsProps {
  onBack: () => void;
}

export const Settings: React.FC<SettingsProps> = ({ onBack }) => {
  const sections = [
    {
      title: 'Configuration',
      items: [
        { icon: Smartphone, label: 'Manage Blocked Apps', value: '6 Apps' },
        { icon: Shield, label: 'Pushup Ratio', value: '1 rep = 3 min' },
      ]
    },
    {
      title: 'Notifications',
      items: [
        { icon: Bell, label: 'Daily Reminders', toggle: true },
        { icon: AlertCircle, label: 'Strict Mode Alerts', toggle: true },
      ]
    },
    {
      title: 'General',
      items: [
        { icon: User, label: 'Account', value: 'Pro Plan' },
        { icon: Info, label: 'About RepScroll', value: 'v1.0.2' },
      ]
    }
  ];

  return (
    <div className="h-screen w-full bg-slate-950 text-white flex flex-col">
      {/* Header */}
      <div className="p-6 flex items-center gap-4 bg-slate-900/50 border-b border-slate-800/50">
        <button 
          onClick={onBack}
          className="w-10 h-10 rounded-full bg-slate-800 flex items-center justify-center hover:bg-slate-700 transition-colors"
        >
          <ArrowLeft size={20} />
        </button>
        <h1 className="text-xl font-bold">Settings</h1>
      </div>

      <div className="flex-1 overflow-y-auto p-6 space-y-8">
        {sections.map((section, idx) => (
          <div key={idx}>
            <h2 className="text-sm font-bold text-slate-500 uppercase tracking-wider mb-4 px-2">{section.title}</h2>
            <div className="bg-slate-900/50 border border-slate-800 rounded-2xl overflow-hidden">
              {section.items.map((item, itemIdx) => (
                <div 
                  key={itemIdx}
                  className={`p-4 flex items-center justify-between cursor-pointer hover:bg-slate-800/50 transition-colors ${
                    itemIdx !== section.items.length - 1 ? 'border-b border-slate-800' : ''
                  }`}
                >
                  <div className="flex items-center gap-3">
                    <div className="w-8 h-8 rounded-lg bg-slate-800 flex items-center justify-center text-cyan-400">
                      <item.icon size={18} />
                    </div>
                    <span className="font-medium text-slate-200">{item.label}</span>
                  </div>
                  
                  {item.toggle !== undefined ? (
                    <div className="w-11 h-6 bg-cyan-500/20 rounded-full relative border border-cyan-500/50">
                      <div className="absolute right-1 top-1 w-3.5 h-3.5 bg-cyan-400 rounded-full shadow-lg" />
                    </div>
                  ) : (
                    <div className="flex items-center gap-2 text-slate-500">
                      <span className="text-sm">{item.value}</span>
                      <ChevronRight size={16} />
                    </div>
                  )}
                </div>
              ))}
            </div>
          </div>
        ))}

        <div className="pt-4 text-center">
             <p className="text-xs text-slate-600 mb-2">RepScroll &copy; 2024</p>
             <button className="text-red-400 text-sm font-medium">Log Out</button>
        </div>
      </div>
    </div>
  );
};