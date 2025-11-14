import { motion } from 'motion/react';
import { Lock, Dumbbell, Clock, TrendingUp, Instagram } from 'lucide-react';
import { Button } from './ui/button';
import type { Screen } from '../App';

interface BlockingOverlayProps {
  navigateTo?: (screen: Screen) => void;
  appName?: string;
  pushupsToday?: number;
}

export function BlockingOverlay({ navigateTo = () => {}, appName = 'Instagram', pushupsToday = 42 }: BlockingOverlayProps) {
  const resetTime = '00:00';
  
  return (
    <div className="min-h-screen bg-gradient-to-br from-gray-950 via-indigo-950 to-purple-950 relative overflow-hidden">
      {/* Animated lock patterns */}
      <div className="absolute inset-0 overflow-hidden">
        <motion.div
          className="absolute top-1/4 left-1/3 w-64 h-64 border-4 border-white/5 rounded-full"
          animate={{
            scale: [1, 1.2, 1],
            opacity: [0.3, 0.1, 0.3],
          }}
          transition={{
            duration: 4,
            repeat: Infinity,
          }}
        />
        <motion.div
          className="absolute bottom-1/4 right-1/3 w-96 h-96 border-4 border-white/5 rounded-full"
          animate={{
            scale: [1.2, 1, 1.2],
            opacity: [0.1, 0.3, 0.1],
          }}
          transition={{
            duration: 4,
            repeat: Infinity,
          }}
        />
      </div>

      <div className="relative z-10 min-h-screen flex flex-col items-center justify-center p-6">
        {/* Locked App Icon */}
        <motion.div
          initial={{ scale: 0, rotate: -180 }}
          animate={{ scale: 1, rotate: 0 }}
          transition={{ type: "spring", duration: 0.8 }}
          className="mb-8 relative"
        >
          {/* App Icon */}
          <div className="relative">
            <div className="w-32 h-32 rounded-3xl bg-gradient-to-br from-purple-600 to-violet-600 flex items-center justify-center shadow-2xl shadow-purple-600/50">
              <Instagram className="w-16 h-16 text-white" />
            </div>
            
            {/* Lock Overlay */}
            <motion.div
              className="absolute inset-0 bg-black/80 backdrop-blur-sm rounded-3xl flex items-center justify-center"
              animate={{
                opacity: [0.6, 0.8, 0.6],
              }}
              transition={{
                duration: 2,
                repeat: Infinity,
              }}
            >
              <Lock className="w-12 h-12 text-white" />
            </motion.div>
          </div>
        </motion.div>

        {/* Blocked Message */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.3 }}
          className="text-center mb-8"
        >
          <h1 className="text-white mb-2">{appName} is Locked</h1>
          <p className="text-gray-400 text-lg">You've used all your screen time for today</p>
        </motion.div>

        {/* Time Until Reset */}
        <motion.div
          initial={{ opacity: 0, scale: 0.9 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ delay: 0.4 }}
          className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 mb-8 border border-white/10 w-full max-w-md"
        >
          <div className="text-center">
            <Clock className="w-8 h-8 text-blue-400 mx-auto mb-3" />
            <div className="text-gray-400 mb-2">Time until reset</div>
            <motion.div
              className="text-white text-5xl"
              animate={{
                opacity: [1, 0.7, 1],
              }}
              transition={{
                duration: 2,
                repeat: Infinity,
              }}
            >
              {resetTime}
            </motion.div>
            <div className="text-gray-500 text-sm mt-2">Tomorrow at midnight</div>
          </div>
        </motion.div>

        {/* Stats Today */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.5 }}
          className="bg-gradient-to-r from-purple-600/20 to-violet-600/20 backdrop-blur-lg rounded-2xl p-5 mb-8 border border-purple-500/20 w-full max-w-md"
        >
          <div className="flex items-center justify-between">
            <div>
              <div className="text-gray-400 text-sm mb-1">Pushups Today</div>
              <div className="text-white text-3xl">{pushupsToday}</div>
            </div>
            <div className="bg-gradient-to-br from-purple-600 to-violet-600 p-4 rounded-xl shadow-lg">
              <TrendingUp className="w-6 h-6 text-white" />
            </div>
          </div>
        </motion.div>

        {/* Action Buttons */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.6 }}
          className="w-full max-w-md space-y-3"
        >
          <motion.div
            whileHover={{ scale: 1.02 }}
            whileTap={{ scale: 0.98 }}
          >
            <Button
              onClick={() => navigateTo('pushup-camera')}
              className="w-full bg-gradient-to-r from-purple-600 to-violet-600 hover:from-purple-700 hover:to-violet-700 text-white py-7 rounded-2xl shadow-xl"
            >
              <Dumbbell className="mr-3 w-6 h-6" />
              <div className="text-left flex-1">
                <div className="text-lg">Do Pushups to Unlock</div>
                <div className="text-sm text-white/80">10 pushups = 30 minutes</div>
              </div>
            </Button>
          </motion.div>

          <Button
            onClick={() => navigateTo('dashboard')}
            variant="outline"
            className="w-full border-white/20 text-white hover:bg-white/10 py-6 rounded-2xl"
          >
            Come Back Tomorrow
          </Button>
        </motion.div>

        {/* Motivational Quote */}
        <motion.div
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          transition={{ delay: 0.8 }}
          className="mt-8 text-center"
        >
          <p className="text-gray-600 text-sm italic max-w-md">
            "The pain you feel today will be the strength you feel tomorrow"
          </p>
        </motion.div>

        {/* Bottom Pulse Animation */}
        <motion.div
          className="absolute bottom-0 left-1/2 -translate-x-1/2 w-full h-1"
          animate={{
            opacity: [0.3, 0.6, 0.3],
          }}
          transition={{
            duration: 2,
            repeat: Infinity,
          }}
        >
          <div className="h-full bg-gradient-to-r from-transparent via-purple-600 to-transparent" />
        </motion.div>
      </div>
    </div>
  );
}
