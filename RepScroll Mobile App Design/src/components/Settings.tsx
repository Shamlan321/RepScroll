import { useState } from 'react';
import { motion } from 'motion/react';
import { ArrowLeft, Clock, Zap, Bell, Info, ChevronRight } from 'lucide-react';
import { Button } from './ui/button';
import { Switch } from './ui/switch';
import { Slider } from './ui/slider';
import type { Screen } from '../App';

interface SettingsProps {
  navigateTo?: (screen: Screen) => void;
}

export function Settings({ navigateTo = () => {} }: SettingsProps) {
  const [pushupRatio, setPushupRatio] = useState(30);
  const [dailyLimit, setDailyLimit] = useState(120);
  const [notifications, setNotifications] = useState(true);

  const ratioOptions = [
    { pushups: 10, minutes: 15 },
    { pushups: 10, minutes: 30 },
    { pushups: 10, minutes: 45 },
  ];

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
            <h1 className="text-white text-2xl">Settings</h1>
          </div>
        </div>

        <div className="px-6 space-y-6">
          {/* Pushup to Time Ratio */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
          >
            <div className="flex items-center gap-3 mb-4">
              <div className="bg-purple-600/20 p-3 rounded-xl border border-purple-500/20">
                <Zap className="w-6 h-6 text-purple-400" />
              </div>
              <div className="flex-1">
                <h2 className="text-white">Pushup to Time Ratio</h2>
                <p className="text-gray-500 text-sm">How much time you earn per set</p>
              </div>
            </div>

            <div className="space-y-3">
              {ratioOptions.map((option, index) => (
                <motion.button
                  key={index}
                  onClick={() => setPushupRatio(option.minutes)}
                  className={`w-full p-4 rounded-2xl border-2 transition-all ${
                    pushupRatio === option.minutes
                      ? 'bg-gradient-to-r from-purple-600/30 to-violet-600/30 border-purple-600'
                      : 'bg-white/5 border-white/10'
                  }`}
                  whileHover={{ scale: 1.02 }}
                  whileTap={{ scale: 0.98 }}
                >
                  <div className="flex items-center justify-between">
                    <div className="text-white">{option.pushups} Pushups</div>
                    <div className="text-gray-500">=</div>
                    <div className="text-white">{option.minutes} Minutes</div>
                  </div>
                </motion.button>
              ))}
            </div>
          </motion.div>

          {/* Daily Time Limit */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.1 }}
          >
            <div className="flex items-center gap-3 mb-6">
              <div className="bg-blue-600/20 p-3 rounded-xl border border-blue-500/20">
                <Clock className="w-6 h-6 text-blue-400" />
              </div>
              <div className="flex-1">
                <h2 className="text-white">Daily Time Limit</h2>
                <p className="text-gray-500 text-sm">Maximum screen time per app</p>
              </div>
            </div>

            <div className="space-y-4">
              <div className="flex items-center justify-between">
                <span className="text-gray-400">Time Limit</span>
                <span className="text-white text-xl">{dailyLimit} min</span>
              </div>
              <Slider
                value={[dailyLimit]}
                onValueChange={(value) => setDailyLimit(value[0])}
                min={30}
                max={240}
                step={15}
                className="w-full"
              />
              <div className="flex justify-between text-gray-600 text-sm">
                <span>30 min</span>
                <span>4 hours</span>
              </div>
            </div>
          </motion.div>

          {/* Reset Time */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-5 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.2 }}
          >
            <button className="w-full flex items-center justify-between">
              <div className="flex items-center gap-4">
                <div className="bg-emerald-600/20 p-3 rounded-xl border border-emerald-500/20">
                  <Clock className="w-6 h-6 text-emerald-400" />
                </div>
                <div className="text-left">
                  <div className="text-white">Daily Reset Time</div>
                  <div className="text-gray-500 text-sm">00:00 (Midnight)</div>
                </div>
              </div>
              <ChevronRight className="w-5 h-5 text-gray-600" />
            </button>
          </motion.div>

          {/* Notifications */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.3 }}
          >
            <div className="flex items-center gap-3 mb-4">
              <div className="bg-amber-600/20 p-3 rounded-xl border border-amber-500/20">
                <Bell className="w-6 h-6 text-amber-400" />
              </div>
              <div className="flex-1">
                <h2 className="text-white">Notifications</h2>
                <p className="text-gray-500 text-sm">Stay motivated with reminders</p>
              </div>
            </div>

            <div className="space-y-3">
              <div className="flex items-center justify-between p-3 bg-white/5 rounded-xl border border-white/5">
                <span className="text-white">Push Notifications</span>
                <Switch checked={notifications} onCheckedChange={setNotifications} />
              </div>
              <div className="flex items-center justify-between p-3 bg-white/5 rounded-xl border border-white/5">
                <span className="text-white">Daily Reminders</span>
                <Switch checked={true} />
              </div>
              <div className="flex items-center justify-between p-3 bg-white/5 rounded-xl border border-white/5">
                <span className="text-white">Streak Alerts</span>
                <Switch checked={true} />
              </div>
            </div>
          </motion.div>

          {/* About Section */}
          <motion.div
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-5 border border-white/10"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.4 }}
          >
            <button className="w-full flex items-center justify-between">
              <div className="flex items-center gap-4">
                <div className="bg-pink-600/20 p-3 rounded-xl border border-pink-500/20">
                  <Info className="w-6 h-6 text-pink-400" />
                </div>
                <div className="text-left">
                  <div className="text-white">About RepScroll</div>
                  <div className="text-gray-500 text-sm">Version 1.0.0</div>
                </div>
              </div>
              <ChevronRight className="w-5 h-5 text-gray-600" />
            </button>
          </motion.div>

          {/* Help & Support */}
          <motion.div
            className="space-y-2"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.5 }}
          >
            <button className="w-full bg-white/5 backdrop-blur-lg rounded-2xl p-4 border border-white/10 text-white text-left hover:bg-white/10 transition-colors">
              Help & Support
            </button>
            <button className="w-full bg-white/5 backdrop-blur-lg rounded-2xl p-4 border border-white/10 text-white text-left hover:bg-white/10 transition-colors">
              Privacy Policy
            </button>
            <button className="w-full bg-white/5 backdrop-blur-lg rounded-2xl p-4 border border-white/10 text-white text-left hover:bg-white/10 transition-colors">
              Terms of Service
            </button>
          </motion.div>
        </div>
      </div>
    </div>
  );
}
