import { motion } from 'motion/react';
import { Plus, Settings, Flame, Clock, Dumbbell, Instagram, Twitter, TrendingUp, ChevronRight } from 'lucide-react';
import { Button } from './ui/button';
import { Switch } from './ui/switch';
import type { Screen } from '../App';

interface DashboardProps {
  navigateTo?: (screen: Screen) => void;
  selectedApps?: string[];
  pushupsCompleted?: number;
  timeEarned?: number;
}

const mockApps = [
  { name: 'Instagram', icon: Instagram, color: 'from-purple-600 to-violet-600', enabled: true, timeLeft: '45m' },
  { name: 'Twitter', icon: Twitter, color: 'from-blue-600 to-cyan-600', enabled: true, timeLeft: '1h 20m' },
  { name: 'TikTok', icon: 'T', color: 'from-gray-800 to-gray-900', enabled: false, timeLeft: '0m' },
];

export function Dashboard({ navigateTo = () => {}, selectedApps, pushupsCompleted, timeEarned }: DashboardProps) {
  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-950 via-purple-950 to-violet-950 relative overflow-hidden">
      {/* Animated background */}
      <div className="absolute inset-0 overflow-hidden">
        <motion.div
          className="absolute top-0 left-1/2 w-96 h-96 bg-purple-600/10 rounded-full blur-3xl"
          animate={{
            x: [-50, 50, -50],
            y: [0, 100, 0],
          }}
          transition={{
            duration: 20,
            repeat: Infinity,
            ease: "easeInOut"
          }}
        />
      </div>

      <div className="relative z-10 pb-24">
        {/* Header */}
        <div className="p-6 flex items-center justify-between">
          <div>
            <motion.h1 
              className="text-white text-2xl mb-1"
              initial={{ opacity: 0, y: -20 }}
              animate={{ opacity: 1, y: 0 }}
            >
              RepScroll
            </motion.h1>
            <p className="text-gray-500">Thursday, Nov 13</p>
          </div>
          <Button
            onClick={() => navigateTo('settings')}
            variant="ghost"
            className="text-white hover:bg-white/5 rounded-full w-12 h-12 p-0"
          >
            <Settings className="w-6 h-6" />
          </Button>
        </div>

        <div className="px-6 space-y-4">
          {/* Streak Card */}
          <motion.div
            className="bg-gradient-to-br from-orange-900/40 to-amber-900/40 backdrop-blur-lg rounded-3xl p-6 border border-orange-500/20"
            initial={{ opacity: 0, scale: 0.9 }}
            animate={{ opacity: 1, scale: 1 }}
            transition={{ delay: 0.1 }}
          >
            <div className="flex items-center justify-between mb-4">
              <div className="flex items-center gap-3">
                <motion.div
                  animate={{
                    rotate: [0, 10, -10, 0],
                  }}
                  transition={{
                    duration: 2,
                    repeat: Infinity,
                    ease: "easeInOut"
                  }}
                >
                  <Flame className="w-8 h-8 text-orange-400" />
                </motion.div>
                <div>
                  <div className="text-gray-500 text-sm">Current Streak</div>
                  <div className="text-white text-2xl">7 Days</div>
                </div>
              </div>
              <div className="text-right">
                <div className="text-gray-500 text-sm">Best Streak</div>
                <div className="text-white text-2xl">14 Days</div>
              </div>
            </div>
            <div className="bg-white/10 rounded-full h-2 overflow-hidden">
              <motion.div
                className="h-full bg-gradient-to-r from-orange-500 to-amber-500"
                initial={{ width: 0 }}
                animate={{ width: '50%' }}
                transition={{ duration: 1, delay: 0.5 }}
              />
            </div>
          </motion.div>

          {/* Today's Stats */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.2 }}
          >
            <h2 className="text-white mb-4">Today's Progress</h2>
            <div className="grid grid-cols-3 gap-4">
              <div className="text-center">
                <motion.div
                  className="w-16 h-16 mx-auto mb-2 bg-gradient-to-br from-purple-600/30 to-violet-600/30 rounded-2xl flex items-center justify-center border border-purple-500/20"
                  whileHover={{ scale: 1.1 }}
                >
                  <Dumbbell className="w-8 h-8 text-purple-400" />
                </motion.div>
                <div className="text-white text-2xl mb-1">42</div>
                <div className="text-gray-500 text-sm">Pushups</div>
              </div>
              <div className="text-center">
                <motion.div
                  className="w-16 h-16 mx-auto mb-2 bg-gradient-to-br from-blue-600/30 to-cyan-600/30 rounded-2xl flex items-center justify-center border border-blue-500/20"
                  whileHover={{ scale: 1.1 }}
                >
                  <Clock className="w-8 h-8 text-blue-400" />
                </motion.div>
                <div className="text-white text-2xl mb-1">2h</div>
                <div className="text-gray-500 text-sm">Earned</div>
              </div>
              <div className="text-center">
                <motion.div
                  className="w-16 h-16 mx-auto mb-2 bg-gradient-to-br from-green-600/30 to-emerald-600/30 rounded-2xl flex items-center justify-center border border-green-500/20"
                  whileHover={{ scale: 1.1 }}
                >
                  <TrendingUp className="w-8 h-8 text-green-400" />
                </motion.div>
                <div className="text-white text-2xl mb-1">1h</div>
                <div className="text-gray-500 text-sm">Remaining</div>
              </div>
            </div>
          </motion.div>

          {/* Apps List */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.3 }}
          >
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-white">Selected Apps</h2>
              <Button
                onClick={() => navigateTo('app-selection')}
                variant="ghost"
                className="text-purple-400 hover:text-purple-300 hover:bg-white/5"
              >
                <Plus className="w-5 h-5 mr-1" />
                Add
              </Button>
            </div>

            {mockApps.length === 0 ? (
              <div className="text-center py-8">
                <p className="text-gray-500 mb-4">No apps selected yet</p>
                <Button
                  onClick={() => navigateTo('app-selection')}
                  className="bg-gradient-to-r from-purple-600 to-violet-600"
                >
                  Add Apps
                </Button>
              </div>
            ) : (
              <div className="space-y-3">
                {mockApps.map((app, index) => (
                  <motion.div
                    key={app.name}
                    className="bg-white/5 rounded-2xl p-4 flex items-center justify-between border border-white/5"
                    initial={{ opacity: 0, x: -20 }}
                    animate={{ opacity: 1, x: 0 }}
                    transition={{ delay: 0.4 + index * 0.1 }}
                    whileHover={{ scale: 1.02 }}
                  >
                    <div className="flex items-center gap-4">
                      <div className={`w-12 h-12 rounded-xl bg-gradient-to-br ${app.color} flex items-center justify-center shadow-lg`}>
                        {typeof app.icon === 'string' ? (
                          <span className="text-white text-xl">{app.icon}</span>
                        ) : (
                          <app.icon className="w-6 h-6 text-white" />
                        )}
                      </div>
                      <div>
                        <div className="text-white">{app.name}</div>
                        <div className="text-gray-500 text-sm">{app.timeLeft} left</div>
                      </div>
                    </div>
                    <Switch checked={app.enabled} />
                  </motion.div>
                ))}
              </div>
            )}
          </motion.div>

          {/* Quick Actions */}
          <motion.div
            className="grid grid-cols-2 gap-4"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.5 }}
          >
            <motion.button
              onClick={() => navigateTo('blocking-overlay')}
              className="bg-white/5 backdrop-blur-lg rounded-2xl p-4 border border-white/10 text-left"
              whileHover={{ scale: 1.05 }}
              whileTap={{ scale: 0.95 }}
            >
              <div className="text-white mb-1">Blocking</div>
              <div className="text-gray-500 text-sm">Preview</div>
            </motion.button>
            <motion.button
              onClick={() => navigateTo('stats')}
              className="bg-white/5 backdrop-blur-lg rounded-2xl p-4 border border-white/10 text-left"
              whileHover={{ scale: 1.05 }}
              whileTap={{ scale: 0.95 }}
            >
              <div className="text-white mb-1">Statistics</div>
              <div className="text-gray-500 text-sm flex items-center">
                View all
                <ChevronRight className="w-4 h-4 ml-1" />
              </div>
            </motion.button>
          </motion.div>
        </div>
      </div>

      {/* Floating Action Button */}
      <motion.button
        onClick={() => navigateTo('pushup-camera')}
        className="fixed bottom-8 left-1/2 -translate-x-1/2 bg-gradient-to-r from-purple-600 to-violet-600 text-white px-8 py-4 rounded-full shadow-2xl flex items-center gap-3"
        whileHover={{ scale: 1.05 }}
        whileTap={{ scale: 0.95 }}
        animate={{
          y: [0, -5, 0],
        }}
        transition={{
          y: {
            duration: 2,
            repeat: Infinity,
            ease: "easeInOut"
          }
        }}
      >
        <Dumbbell className="w-6 h-6" />
        <span className="text-lg">Start Pushups</span>
      </motion.button>
    </div>
  );
}