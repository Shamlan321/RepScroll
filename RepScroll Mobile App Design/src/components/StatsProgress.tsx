import { motion } from 'motion/react';
import { ArrowLeft, TrendingUp, Flame, Calendar, Trophy, Dumbbell } from 'lucide-react';
import { Button } from './ui/button';
import type { Screen } from '../App';

interface StatsProgressProps {
  navigateTo?: (screen: Screen) => void;
  pushupsCompleted?: number;
}

const weeklyData = [
  { day: 'Mon', pushups: 30, time: 90 },
  { day: 'Tue', pushups: 45, time: 135 },
  { day: 'Wed', pushups: 20, time: 60 },
  { day: 'Thu', pushups: 50, time: 150 },
  { day: 'Fri', pushups: 42, time: 126 },
  { day: 'Sat', pushups: 35, time: 105 },
  { day: 'Sun', pushups: 40, time: 120 },
];

const maxPushups = Math.max(...weeklyData.map(d => d.pushups));

export function StatsProgress({ navigateTo = () => {}, pushupsCompleted }: StatsProgressProps) {
  const totalPushups = weeklyData.reduce((sum, d) => sum + d.pushups, 0);
  const totalTime = weeklyData.reduce((sum, d) => sum + d.time, 0);

  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-950 via-purple-950 to-violet-950">
      <div className="pb-24">
        {/* Header */}
        <div className="p-6">
          <div className="flex items-center gap-4 mb-6">
            <Button
              onClick={() => navigateTo('dashboard')}
              variant="ghost"
              className="text-white hover:bg-white/5 rounded-full w-12 h-12 p-0"
            >
              <ArrowLeft className="w-6 h-6" />
            </Button>
            <h1 className="text-white text-2xl">Statistics</h1>
          </div>
        </div>

        <div className="px-6 space-y-6">
          {/* Today's Summary */}
          <motion.div
            className="bg-gradient-to-br from-purple-600/20 to-violet-600/20 backdrop-blur-lg rounded-3xl p-6 border border-purple-500/20"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
          >
            <h2 className="text-white mb-4">Today's Summary</h2>
            <div className="grid grid-cols-3 gap-4">
              <div className="text-center">
                <div className="w-16 h-16 mx-auto mb-2 bg-gradient-to-br from-purple-600/30 to-violet-600/30 rounded-2xl flex items-center justify-center border border-purple-500/20">
                  <Dumbbell className="w-8 h-8 text-purple-400" />
                </div>
                <div className="text-white text-2xl mb-1">42</div>
                <div className="text-gray-500 text-sm">Pushups</div>
              </div>
              <div className="text-center">
                <div className="w-16 h-16 mx-auto mb-2 bg-gradient-to-br from-blue-600/30 to-cyan-600/30 rounded-2xl flex items-center justify-center border border-blue-500/20">
                  <TrendingUp className="w-8 h-8 text-blue-400" />
                </div>
                <div className="text-white text-2xl mb-1">2h</div>
                <div className="text-gray-500 text-sm">Earned</div>
              </div>
              <div className="text-center">
                <div className="w-16 h-16 mx-auto mb-2 bg-gradient-to-br from-orange-600/30 to-amber-600/30 rounded-2xl flex items-center justify-center border border-orange-500/20">
                  <Flame className="w-8 h-8 text-orange-400" />
                </div>
                <div className="text-white text-2xl mb-1">7</div>
                <div className="text-gray-500 text-sm">Day Streak</div>
              </div>
            </div>
          </motion.div>

          {/* Weekly Chart */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.1 }}
          >
            <div className="flex items-center justify-between mb-6">
              <h2 className="text-white">This Week</h2>
              <div className="text-gray-500 text-sm">Nov 7 - Nov 13</div>
            </div>

            {/* Bar Chart */}
            <div className="flex items-end justify-between h-48 mb-4">
              {weeklyData.map((data, index) => (
                <div key={data.day} className="flex-1 flex flex-col items-center gap-2">
                  <motion.div
                    className="w-full max-w-[40px] bg-gradient-to-t from-purple-600 to-violet-600 rounded-t-lg relative group"
                    initial={{ height: 0 }}
                    animate={{ height: `${(data.pushups / maxPushups) * 100}%` }}
                    transition={{ delay: 0.2 + index * 0.1, duration: 0.5 }}
                    whileHover={{ scale: 1.05 }}
                  >
                    {/* Tooltip */}
                    <div className="absolute bottom-full left-1/2 -translate-x-1/2 mb-2 bg-black/90 backdrop-blur-lg rounded-lg px-3 py-2 text-white text-sm whitespace-nowrap opacity-0 group-hover:opacity-100 transition-opacity pointer-events-none border border-white/10">
                      <div>{data.pushups} pushups</div>
                      <div className="text-gray-400 text-xs">{data.time} min</div>
                    </div>
                  </motion.div>
                  <div className="text-gray-500 text-sm">{data.day}</div>
                </div>
              ))}
            </div>

            {/* Week Stats */}
            <div className="grid grid-cols-2 gap-4 pt-4 border-t border-white/10">
              <div>
                <div className="text-gray-500 text-sm mb-1">Total Pushups</div>
                <div className="text-white text-2xl">{totalPushups}</div>
              </div>
              <div>
                <div className="text-gray-500 text-sm mb-1">Time Earned</div>
                <div className="text-white text-2xl">{Math.floor(totalTime / 60)}h {totalTime % 60}m</div>
              </div>
            </div>
          </motion.div>

          {/* Current Streak */}
          <motion.div
            className="bg-gradient-to-br from-orange-900/40 to-amber-900/40 backdrop-blur-lg rounded-3xl p-6 border border-orange-500/20"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.2 }}
          >
            <div className="flex items-center gap-4 mb-4">
              <motion.div
                animate={{
                  rotate: [0, 10, -10, 0],
                }}
                transition={{
                  duration: 2,
                  repeat: Infinity,
                }}
              >
                <Flame className="w-10 h-10 text-orange-400" />
              </motion.div>
              <div className="flex-1">
                <h2 className="text-white mb-1">Current Streak</h2>
                <div className="text-orange-400">Keep the momentum going!</div>
              </div>
              <div className="text-right">
                <div className="text-white text-4xl">7</div>
                <div className="text-gray-500 text-sm">Days</div>
              </div>
            </div>

            {/* Calendar View */}
            <div className="grid grid-cols-7 gap-2 mt-4">
              {[...Array(14)].map((_, i) => (
                <motion.div
                  key={i}
                  className={`aspect-square rounded-lg ${
                    i < 7
                      ? 'bg-gradient-to-br from-orange-600 to-amber-600'
                      : 'bg-white/10'
                  }`}
                  initial={{ scale: 0, opacity: 0 }}
                  animate={{ scale: 1, opacity: 1 }}
                  transition={{ delay: 0.3 + i * 0.03 }}
                  whileHover={{ scale: 1.1 }}
                />
              ))}
            </div>
          </motion.div>

          {/* Lifetime Stats */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.3 }}
          >
            <div className="flex items-center gap-3 mb-6">
              <Trophy className="w-8 h-8 text-amber-400" />
              <h2 className="text-white">Lifetime Achievements</h2>
            </div>

            <div className="space-y-4">
              <div className="flex items-center justify-between p-4 bg-white/5 rounded-2xl border border-white/5">
                <div>
                  <div className="text-white">Total Pushups</div>
                  <div className="text-gray-500 text-sm">All time</div>
                </div>
                <div className="text-white text-3xl">2,847</div>
              </div>

              <div className="flex items-center justify-between p-4 bg-white/5 rounded-2xl border border-white/5">
                <div>
                  <div className="text-white">Time Earned</div>
                  <div className="text-gray-500 text-sm">Total hours</div>
                </div>
                <div className="text-white text-3xl">142h</div>
              </div>

              <div className="flex items-center justify-between p-4 bg-white/5 rounded-2xl border border-white/5">
                <div>
                  <div className="text-white">Best Streak</div>
                  <div className="text-gray-500 text-sm">Longest run</div>
                </div>
                <div className="text-white text-3xl">14 days</div>
              </div>

              <div className="flex items-center justify-between p-4 bg-white/5 rounded-2xl border border-white/5">
                <div>
                  <div className="text-white">Apps Managed</div>
                  <div className="text-gray-500 text-sm">Currently tracking</div>
                </div>
                <div className="text-white text-3xl">3</div>
              </div>
            </div>
          </motion.div>

          {/* Achievements */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.4 }}
          >
            <h2 className="text-white mb-4">Achievements</h2>
            <div className="grid grid-cols-4 gap-3">
              {[
                { emoji: '🔥', label: '7 Day', unlocked: true },
                { emoji: '💪', label: '100', unlocked: true },
                { emoji: '⚡', label: 'Speed', unlocked: true },
                { emoji: '🏆', label: '1000', unlocked: false },
                { emoji: '🌟', label: '30 Day', unlocked: false },
                { emoji: '👑', label: 'Legend', unlocked: false },
                { emoji: '💎', label: 'Elite', unlocked: false },
                { emoji: '🎯', label: 'Focus', unlocked: false },
              ].map((achievement, index) => (
                <motion.div
                  key={index}
                  className={`aspect-square rounded-2xl flex flex-col items-center justify-center ${
                    achievement.unlocked
                      ? 'bg-gradient-to-br from-amber-600/30 to-orange-600/30 border-2 border-amber-500/50'
                      : 'bg-white/5 border-2 border-white/10'
                  }`}
                  initial={{ scale: 0, opacity: 0 }}
                  animate={{ scale: 1, opacity: 1 }}
                  transition={{ delay: 0.5 + index * 0.05 }}
                  whileHover={{ scale: 1.05 }}
                >
                  <div className={`text-2xl mb-1 ${!achievement.unlocked && 'grayscale opacity-40'}`}>
                    {achievement.emoji}
                  </div>
                  <div className={`text-xs ${achievement.unlocked ? 'text-amber-400' : 'text-gray-600'}`}>
                    {achievement.label}
                  </div>
                </motion.div>
              ))}
            </div>
          </motion.div>
        </div>
      </div>
    </div>
  );
}
