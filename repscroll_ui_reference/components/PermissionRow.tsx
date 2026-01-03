import React from 'react';
import { Check, X } from 'lucide-react';

interface PermissionRowProps {
  title: string;
  description: string;
  granted: boolean;
  onToggle: () => void;
}

export const PermissionRow: React.FC<PermissionRowProps> = ({ title, description, granted, onToggle }) => {
  return (
    <div 
      onClick={onToggle}
      className={`p-4 rounded-xl border flex items-center justify-between cursor-pointer transition-colors ${
        granted 
          ? 'bg-green-500/10 border-green-500/30' 
          : 'bg-slate-800/50 border-slate-700 hover:bg-slate-800'
      }`}
    >
      <div>
        <h3 className={`font-medium ${granted ? 'text-green-400' : 'text-slate-200'}`}>{title}</h3>
        <p className="text-xs text-slate-400 mt-1">{description}</p>
      </div>
      <div className={`w-6 h-6 rounded-full flex items-center justify-center border ${
        granted ? 'bg-green-500 border-green-500' : 'border-slate-500'
      }`}>
        {granted && <Check size={14} className="text-white" />}
      </div>
    </div>
  );
};