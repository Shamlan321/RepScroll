import { motion } from 'motion/react';
import { Trophy, Clock, Dumbbell, Sparkles, ArrowRight } from 'lucide-react';
import { Button } from './ui/button';
import type { Screen } from '../App';

interface PushupCompletionProps {
  navigateTo?: (screen: Screen) => void;
  pushupsCompleted?: number;
  timeEarned?: number;
  blockedApp?: string;
}

export function PushupCompletion({ navigateTo = () => {}, pushupsCompleted = 10, timeEarned = 30, blockedApp }: PushupCompletionProps) {
  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-950 via-purple-950 to-violet-950 relative overflow-hidden">
      {/* Animated background */}
      <div className="absolute inset-0 overflow-hidden">
        <motion.div
          className="absolute top-1/4 left-1/4 w-96 h-96 bg-purple-600/20 rounded-full blur-3xl"
          animate={{
            scale: [1, 1.5, 1],
            opacity: [0.3, 0.6, 0.3],
          }}
          transition={{
            duration: 3,
            repeat: Infinity,
            ease: "easeInOut"
          }}
        />
        <motion.div
          className="absolute bottom-1/4 right-1/4 w-96 h-96 bg-violet-600/20 rounded-full blur-3xl"
          animate={{
            scale: [1.5, 1, 1.5],
            opacity: [0.6, 0.3, 0.6],
          }}
          transition={{
            duration: 3,
            repeat: Infinity,
            ease: "easeInOut"
          }}
        />
      </div>

      <div className="relative z-10 min-h-screen flex flex-col items-center justify-center p-6">
        {/* Success Icon */}
        <motion.div
          initial={{ scale: 0, rotate: -180 }}
          animate={{ scale: 1, rotate: 0 }}
          transition={{ type: "spring", duration: 0.8 }}
          className="mb-8"
        >
          <div className="relative">
            <motion.div
              className="absolute inset-0 bg-gradient-to-r from-amber-500 to-orange-500 rounded-full blur-2xl"
              animate={{
                scale: [1, 1.2, 1],
                opacity: [0.5, 0.8, 0.5],
              }}
              transition={{
                duration: 2,
                repeat: Infinity,
              }}
            />
            <div className="relative bg-gradient-to-br from-amber-500 to-orange-600 p-6 rounded-full shadow-2xl">
              <Trophy className="w-16 h-16 text-white" />
            </div>
          </div>
        </motion.div>

        {/* Success Message */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.3 }}
          className="text-center mb-8"
        >
          <h1 className="text-white mb-2">Amazing Work!</h1>
          <p className="text-gray-400 text-lg">You've earned your scroll time</p>
        </motion.div>

        {/* Stats Cards */}
        <div className="w-full max-w-md space-y-4 mb-8">
          <motion.div
            initial={{ opacity: 0, x: -50 }}
            animate={{ opacity: 1, x: 0 }}
            transition={{ delay: 0.4 }}
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
          >
            <div className="flex items-center gap-4">
              <div className="bg-gradient-to-br from-purple-600/30 to-violet-600/30 p-4 rounded-2xl border border-purple-500/20">
                <Dumbbell className="w-8 h-8 text-purple-400" />
              </div>
              <div className="flex-1">
                <div className="text-gray-400 mb-1">Pushups Completed</div>
                <motion.div
                  className="text-white text-4xl"
                  initial={{ scale: 0 }}
                  animate={{ scale: 1 }}
                  transition={{ delay: 0.6, type: "spring" }}
                >
                  {pushupsCompleted}
                </motion.div>
              </div>
              <Sparkles className="w-6 h-6 text-amber-400" />
            </div>
          </motion.div>

          <motion.div
            initial={{ opacity: 0, x: 50 }}
            animate={{ opacity: 1, x: 0 }}
            transition={{ delay: 0.5 }}
            className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 border border-white/10"
          >
            <div className="flex items-center gap-4">
              <div className="bg-gradient-to-br from-blue-600/30 to-cyan-600/30 p-4 rounded-2xl border border-blue-500/20">
                <Clock className="w-8 h-8 text-blue-400" />
              </div>
              <div className="flex-1">
                <div className="text-gray-400 mb-1">Screen Time Earned</div>
                <motion.div
                  className="text-white text-4xl"
                  initial={{ scale: 0 }}
                  animate={{ scale: 1 }}
                  transition={{ delay: 0.7, type: "spring" }}
                >
                  {timeEarned} min
                </motion.div>
              </div>
              <Sparkles className="w-6 h-6 text-amber-400" />
            </div>
          </motion.div>
        </div>

        {/* Motivational Message */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.8 }}
          className="bg-gradient-to-r from-emerald-600/20 to-green-600/20 backdrop-blur-lg rounded-2xl p-4 mb-8 border border-emerald-500/20"
        >
          <p className="text-emerald-400 text-center">
            🔥 Keep this momentum going! Every rep counts!
          </p>
        </motion.div>

        {/* Action Buttons */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.9 }}
          className="w-full max-w-md space-y-3"
        >
          <Button
            onClick={() => navigateTo('dashboard')}
            className="w-full bg-gradient-to-r from-purple-600 to-violet-600 hover:from-purple-700 hover:to-violet-700 text-white py-6 rounded-2xl shadow-xl"
          >
            <span>Return to Dashboard</span>
            <ArrowRight className="ml-2 w-5 h-5" />
          </Button>
          <Button
            onClick={() => navigateTo('pushup-camera')}
            variant="outline"
            className="w-full border-white/20 text-white hover:bg-white/10 py-6 rounded-2xl"
          >
            <Dumbbell className="mr-2 w-5 h-5" />
            Do More Pushups
          </Button>
        </motion.div>

        {/* Streak Bonus */}
        <motion.div
          initial={{ opacity: 0, scale: 0.8 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ delay: 1 }}
          className="mt-8 text-center"
        >
          <div className="text-gray-500 text-sm mb-2">Daily Streak</div>
          <div className="flex items-center gap-2 justify-center">
            {[...Array(7)].map((_, i) => (
              <motion.div
                key={i}
                className="w-2 h-2 rounded-full bg-gradient-to-r from-orange-500 to-amber-500"
                initial={{ scale: 0 }}
                animate={{ scale: 1 }}
                transition={{ delay: 1.1 + i * 0.1 }}
              />
            ))}
          </div>
        </motion.div>
      </div>
    </div>
  );
}
