import { useState, useEffect } from 'react';
import { motion, AnimatePresence } from 'motion/react';
import { X, Camera, CheckCircle2, TrendingUp } from 'lucide-react';
import { Button } from './ui/button';
import type { Screen } from '../App';

interface PushupCameraProps {
  navigateTo?: (screen: Screen) => void;
  onComplete?: (count: number) => void;
}

export function PushupCamera({ navigateTo = () => {}, onComplete = () => {} }: PushupCameraProps) {
  const [count, setCount] = useState(0);
  const [target] = useState(10);
  const [isCountingDown, setIsCountingDown] = useState(true);
  const [countdown, setCountdown] = useState(3);
  const [poseFeedback, setPoseFeedback] = useState('Get in position...');

  useEffect(() => {
    if (isCountingDown && countdown > 0) {
      const timer = setTimeout(() => setCountdown(countdown - 1), 1000);
      return () => clearTimeout(timer);
    } else if (countdown === 0) {
      setIsCountingDown(false);
      setPoseFeedback('Good form! Keep going!');
    }
  }, [countdown, isCountingDown]);

  // Simulate pushup counting
  useEffect(() => {
    if (!isCountingDown && count < target) {
      const interval = setInterval(() => {
        setCount(prev => {
          if (prev < target) {
            const feedbacks = [
              'Perfect form!',
              'Keep it up!',
              'You got this!',
              'Great posture!',
              'Almost there!',
            ];
            setPoseFeedback(feedbacks[Math.floor(Math.random() * feedbacks.length)]);
            return prev + 1;
          }
          return prev;
        });
      }, 2000);
      return () => clearInterval(interval);
    }
  }, [isCountingDown, count, target]);

  const handleStop = () => {
    if (count > 0) {
      onComplete(count);
    } else {
      navigateTo('dashboard');
    }
  };

  const progress = (count / target) * 100;

  return (
    <div className="min-h-screen bg-black relative overflow-hidden">
      {/* Camera Preview Background */}
      <div className="absolute inset-0 bg-gradient-to-br from-indigo-950/20 via-purple-950/20 to-violet-950/20" />
      
      {/* Camera Grid Overlay */}
      <div className="absolute inset-0 opacity-10">
        <div className="w-full h-full grid grid-cols-3 grid-rows-3">
          {[...Array(9)].map((_, i) => (
            <div key={i} className="border border-white/20" />
          ))}
        </div>
      </div>

      {/* Pose Detection Visual */}
      <div className="absolute inset-0 flex items-center justify-center">
        <motion.div
          className="w-64 h-96 border-4 border-purple-600/50 rounded-3xl relative"
          animate={{
            borderColor: count > 0 && !isCountingDown ? ['#9333ea', '#7c3aed', '#9333ea'] : '#9333ea',
          }}
          transition={{
            duration: 2,
            repeat: Infinity,
            ease: "easeInOut"
          }}
        >
          {/* Pose points */}
          <motion.div
            className="absolute top-1/4 left-1/2 -translate-x-1/2 w-3 h-3 bg-purple-400 rounded-full shadow-lg shadow-purple-400/50"
            animate={{ scale: [1, 1.5, 1] }}
            transition={{ duration: 1, repeat: Infinity }}
          />
          <motion.div
            className="absolute top-1/3 left-1/4 w-3 h-3 bg-purple-400 rounded-full shadow-lg shadow-purple-400/50"
            animate={{ scale: [1, 1.5, 1] }}
            transition={{ duration: 1, repeat: Infinity, delay: 0.2 }}
          />
          <motion.div
            className="absolute top-1/3 right-1/4 w-3 h-3 bg-purple-400 rounded-full shadow-lg shadow-purple-400/50"
            animate={{ scale: [1, 1.5, 1] }}
            transition={{ duration: 1, repeat: Infinity, delay: 0.4 }}
          />
        </motion.div>
      </div>

      <div className="relative z-10 h-screen flex flex-col">
        {/* Top Bar */}
        <div className="p-6 flex items-center justify-between">
          <Button
            onClick={handleStop}
            variant="ghost"
            className="text-white hover:bg-white/10 rounded-full w-12 h-12 p-0"
          >
            <X className="w-6 h-6" />
          </Button>
          <div className="bg-black/50 backdrop-blur-lg px-4 py-2 rounded-full border border-purple-500/20">
            <Camera className="w-5 h-5 text-purple-400 inline mr-2" />
            <span className="text-white">AI Tracking Active</span>
          </div>
          <div className="w-12" />
        </div>

        {/* Center Content */}
        <div className="flex-1 flex flex-col items-center justify-center px-6">
          <AnimatePresence mode="wait">
            {isCountingDown ? (
              <motion.div
                key="countdown"
                initial={{ scale: 0, opacity: 0 }}
                animate={{ scale: 1, opacity: 1 }}
                exit={{ scale: 0, opacity: 0 }}
                className="text-center"
              >
                <motion.div
                  className="text-white text-9xl mb-4"
                  animate={{
                    scale: countdown === 0 ? [1, 1.2, 0] : [1.2, 1],
                  }}
                  transition={{ duration: 0.5 }}
                >
                  {countdown}
                </motion.div>
                <p className="text-gray-400 text-xl">{poseFeedback}</p>
              </motion.div>
            ) : (
              <motion.div
                key="counter"
                initial={{ scale: 0, opacity: 0 }}
                animate={{ scale: 1, opacity: 1 }}
                className="text-center"
              >
                <motion.div
                  className="text-white text-9xl mb-2"
                  animate={{
                    scale: [1, 1.1, 1],
                  }}
                  transition={{
                    duration: 0.3,
                  }}
                  key={count}
                >
                  {count}
                </motion.div>
                <div className="text-gray-400 text-2xl mb-6">/ {target} pushups</div>
                
                <motion.div
                  className="flex items-center gap-2 bg-purple-600/20 backdrop-blur-lg px-4 py-2 rounded-full border border-purple-500/20"
                  animate={{ opacity: [0.5, 1, 0.5] }}
                  transition={{ duration: 1.5, repeat: Infinity }}
                >
                  <CheckCircle2 className="w-5 h-5 text-purple-400" />
                  <span className="text-purple-400">{poseFeedback}</span>
                </motion.div>
              </motion.div>
            )}
          </AnimatePresence>
        </div>

        {/* Bottom Info */}
        <div className="p-6 space-y-4">
          {/* Progress Bar */}
          <div>
            <div className="flex items-center justify-between mb-2">
              <span className="text-gray-400 text-sm">Progress</span>
              <span className="text-gray-400 text-sm">{Math.round(progress)}%</span>
            </div>
            <div className="bg-white/10 backdrop-blur-lg rounded-full h-3 overflow-hidden border border-white/10">
              <motion.div
                className="h-full bg-gradient-to-r from-purple-600 via-violet-600 to-purple-600"
                initial={{ width: 0 }}
                animate={{ width: `${progress}%` }}
                transition={{ duration: 0.5 }}
              />
            </div>
          </div>

          {/* Time Earned */}
          <div className="bg-gradient-to-r from-purple-600/20 to-violet-600/20 backdrop-blur-lg rounded-2xl p-4 border border-purple-500/20">
            <div className="flex items-center justify-between">
              <div>
                <div className="text-gray-400 text-sm mb-1">Screen Time Earning</div>
                <div className="text-white text-2xl">{Math.floor(count / 10) * 30} minutes</div>
              </div>
              <div className="bg-gradient-to-br from-purple-600 to-violet-600 p-3 rounded-xl shadow-lg">
                <TrendingUp className="w-6 h-6 text-white" />
              </div>
            </div>
          </div>

          {/* Stop Button */}
          <Button
            onClick={handleStop}
            variant="outline"
            className="w-full border-white/20 text-white hover:bg-white/10 py-6 rounded-2xl"
          >
            {count > 0 ? 'Finish Session' : 'Cancel'}
          </Button>
        </div>
      </div>
    </div>
  );
}
