import { ArrowLeft } from 'lucide-react';
import { Button } from './ui/button';
import { BarChart, Bar, XAxis, ResponsiveContainer } from 'recharts';

const weekData = [
  { day: 'Mon', pushups: 20 },
  { day: 'Tue', pushups: 18 },
  { day: 'Wed', pushups: 12 },
  { day: 'Thu', pushups: 15 },
  { day: 'Fri', pushups: 10 },
  { day: 'Sat', pushups: 15 },
  { day: 'Sun', pushups: 15 },
];

export function StatsScreen() {
  return (
    <div className="w-[393px] h-[852px] bg-[#0A0A0A] flex flex-col px-6 py-12">
      {/* Header */}
      <div className="flex items-center gap-4 mb-8">
        <Button variant="ghost" size="icon" className="text-white">
          <ArrowLeft className="w-6 h-6" />
        </Button>
        <h2 className="text-3xl text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
          Your Progress
        </h2>
      </div>
      
      {/* Chart */}
      <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg mb-6">
        <ResponsiveContainer width="100%" height={200}>
          <BarChart data={weekData}>
            <XAxis 
              dataKey="day" 
              tick={{ fill: '#666', fontSize: 12 }}
              axisLine={false}
              tickLine={false}
            />
            <Bar 
              dataKey="pushups" 
              fill="#00D9FF" 
              radius={[8, 8, 0, 0]}
              label={{ 
                position: 'top', 
                fill: '#fff', 
                fontSize: 12,
                fontFamily: 'Raleway',
                fontWeight: 700
              }}
            />
          </BarChart>
        </ResponsiveContainer>
      </div>
      
      {/* Summary Cards */}
      <div className="grid grid-cols-2 gap-4 mb-8">
        <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg">
          <div className="text-gray-400 text-sm mb-2" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Total Pushups</div>
          <div className="text-4xl text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>105</div>
        </div>
        
        <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg">
          <div className="text-gray-400 text-sm mb-2" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Time Earned</div>
          <div className="text-4xl text-[#39FF14]" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>210m</div>
        </div>
        
        <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg">
          <div className="text-gray-400 text-sm mb-2" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Active Days</div>
          <div className="text-4xl text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>7</div>
        </div>
        
        <div className="bg-[#2A2A2A] rounded-2xl p-5 shadow-lg">
          <div className="text-gray-400 text-sm mb-2" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Daily Average</div>
          <div className="text-4xl text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>15</div>
        </div>
      </div>
      
      {/* Streak Badge */}
      <div className="bg-gradient-to-br from-[#FF9500] to-[#FF4444] rounded-2xl p-6 shadow-lg shadow-[#FF9500]/30 flex items-center justify-center">
        <div className="text-center">
          <div className="text-5xl mb-2">🔥</div>
          <div className="text-2xl text-white" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
            7 Day Streak!
          </div>
        </div>
      </div>
    </div>
  );
}
