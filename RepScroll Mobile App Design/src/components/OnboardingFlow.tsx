import { useState, useEffect } from 'react';
import { motion, AnimatePresence } from 'motion/react';
import { ArrowRight, Smartphone, Zap, Shield, Camera, Eye } from 'lucide-react';
import { Button } from './ui/button';

interface OnboardingFlowProps {
  onComplete?: () => void;
  initialStep?: number;
}

export function OnboardingFlow({ onComplete, initialStep = 1 }: OnboardingFlowProps) {
  const [step, setStep] = useState(initialStep);

  useEffect(() => {
    setStep(initialStep);
  }, [initialStep]);

  const nextStep = () => {
    if (step < 3) {
      setStep(step + 1);
    } else if (onComplete) {
      onComplete();
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-950 via-purple-950 to-violet-950 relative overflow-hidden">
      {/* Animated background elements */}
      <div className="absolute inset-0 overflow-hidden">
        <motion.div
          className="absolute -top-20 -left-20 w-96 h-96 bg-purple-600/20 rounded-full blur-3xl"
          animate={{
            scale: [1, 1.2, 1],
            opacity: [0.3, 0.5, 0.3],
          }}
          transition={{
            duration: 8,
            repeat: Infinity,
            ease: "easeInOut"
          }}
        />
        <motion.div
          className="absolute -bottom-20 -right-20 w-96 h-96 bg-violet-600/20 rounded-full blur-3xl"
          animate={{
            scale: [1.2, 1, 1.2],
            opacity: [0.5, 0.3, 0.5],
          }}
          transition={{
            duration: 8,
            repeat: Infinity,
            ease: "easeInOut"
          }}
        />
      </div>

      <div className="relative z-10 flex flex-col min-h-screen p-6">
        {/* Progress indicators */}
        <div className="flex gap-2 mb-12 mt-4">
          {[1, 2, 3].map((i) => (
            <motion.div
              key={i}
              className="flex-1 h-1 rounded-full bg-white/10 overflow-hidden"
            >
              <motion.div
                className="h-full bg-gradient-to-r from-purple-500 via-violet-500 to-purple-500"
                initial={{ width: 0 }}
                animate={{ width: i <= step ? '100%' : '0%' }}
                transition={{ duration: 0.5 }}
              />
            </motion.div>
          ))}
        </div>

        <AnimatePresence mode="wait">
          {step === 1 && (
            <motion.div
              key="step1"
              initial={{ opacity: 0, x: 50 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -50 }}
              className="flex-1 flex flex-col justify-center"
            >
              <motion.div
                className="mb-8"
                animate={{
                  rotate: [0, 5, -5, 0],
                }}
                transition={{
                  duration: 2,
                  repeat: Infinity,
                  ease: "easeInOut"
                }}
              >
                <div className="w-24 h-24 mx-auto rounded-3xl bg-gradient-to-br from-purple-600 to-violet-600 flex items-center justify-center shadow-2xl shadow-purple-500/50">
                  <Smartphone className="w-12 h-12 text-white" />
                </div>
              </motion.div>
              
              <h1 className="text-white text-center mb-4">
                Scrolling is Stealing Your Life
              </h1>
              <p className="text-gray-400 text-center max-w-md mx-auto mb-8">
                The average person spends 3+ hours daily on social media. 
                That's 45+ days per year. What if you could earn that time?
              </p>

              <div className="mt-auto">
                <Button
                  onClick={nextStep}
                  className="w-full bg-gradient-to-r from-purple-600 to-violet-600 hover:from-purple-700 hover:to-violet-700 text-white py-6 rounded-2xl shadow-xl shadow-purple-500/20"
                >
                  Next
                  <ArrowRight className="ml-2 w-5 h-5" />
                </Button>
              </div>
            </motion.div>
          )}

          {step === 2 && (
            <motion.div
              key="step2"
              initial={{ opacity: 0, x: 50 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -50 }}
              className="flex-1 flex flex-col justify-center"
            >
              <motion.div
                className="mb-8"
                animate={{
                  y: [0, -10, 0],
                }}
                transition={{
                  duration: 1.5,
                  repeat: Infinity,
                  ease: "easeInOut"
                }}
              >
                <div className="w-24 h-24 mx-auto rounded-3xl bg-gradient-to-br from-violet-600 to-purple-600 flex items-center justify-center shadow-2xl shadow-violet-500/50">
                  <Zap className="w-12 h-12 text-white" />
                </div>
              </motion.div>
              
              <h1 className="text-white text-center mb-4">
                Earn Every Scroll with Pushups
              </h1>
              <p className="text-gray-400 text-center max-w-md mx-auto mb-8">
                Do pushups, earn screen time. It's that simple. 
                10 pushups = 30 minutes of guilt-free scrolling.
              </p>

              <div className="bg-white/5 backdrop-blur-lg rounded-3xl p-6 mb-8 border border-white/10">
                <div className="grid grid-cols-3 gap-4 text-center">
                  <div>
                    <div className="text-4xl text-violet-400 mb-2">10</div>
                    <div className="text-gray-500 text-sm">Pushups</div>
                  </div>
                  <div className="flex items-center justify-center">
                    <div className="text-gray-600 text-2xl">=</div>
                  </div>
                  <div>
                    <div className="text-4xl text-purple-400 mb-2">30</div>
                    <div className="text-gray-500 text-sm">Minutes</div>
                  </div>
                </div>
              </div>

              <div className="mt-auto">
                <Button
                  onClick={nextStep}
                  className="w-full bg-gradient-to-r from-purple-600 to-violet-600 hover:from-purple-700 hover:to-violet-700 text-white py-6 rounded-2xl shadow-xl shadow-purple-500/20"
                >
                  Next
                  <ArrowRight className="ml-2 w-5 h-5" />
                </Button>
              </div>
            </motion.div>
          )}

          {step === 3 && (
            <motion.div
              key="step3"
              initial={{ opacity: 0, x: 50 }}
              animate={{ opacity: 1, x: 0 }}
              exit={{ opacity: 0, x: -50 }}
              className="flex-1 flex flex-col justify-center"
            >
              <h1 className="text-white text-center mb-8">
                We'll Need Some Permissions
              </h1>

              <div className="space-y-4 mb-8">
                <motion.div
                  className="bg-white/5 backdrop-blur-lg rounded-2xl p-5 border border-white/10"
                  whileHover={{ scale: 1.02 }}
                >
                  <div className="flex items-start gap-4">
                    <div className="bg-purple-600/20 p-3 rounded-xl border border-purple-500/20">
                      <Eye className="w-6 h-6 text-purple-400" />
                    </div>
                    <div className="flex-1">
                      <h3 className="text-white mb-1">Accessibility Service</h3>
                      <p className="text-gray-500 text-sm">
                        To monitor your app usage and show blocking overlays
                      </p>
                    </div>
                  </div>
                </motion.div>

                <motion.div
                  className="bg-white/5 backdrop-blur-lg rounded-2xl p-5 border border-white/10"
                  whileHover={{ scale: 1.02 }}
                >
                  <div className="flex items-start gap-4">
                    <div className="bg-violet-600/20 p-3 rounded-xl border border-violet-500/20">
                      <Camera className="w-6 h-6 text-violet-400" />
                    </div>
                    <div className="flex-1">
                      <h3 className="text-white mb-1">Camera Access</h3>
                      <p className="text-gray-500 text-sm">
                        To count your pushups using AI pose detection
                      </p>
                    </div>
                  </div>
                </motion.div>

                <motion.div
                  className="bg-white/5 backdrop-blur-lg rounded-2xl p-5 border border-white/10"
                  whileHover={{ scale: 1.02 }}
                >
                  <div className="flex items-start gap-4">
                    <div className="bg-indigo-600/20 p-3 rounded-xl border border-indigo-500/20">
                      <Shield className="w-6 h-6 text-indigo-400" />
                    </div>
                    <div className="flex-1">
                      <h3 className="text-white mb-1">Display Over Apps</h3>
                      <p className="text-gray-500 text-sm">
                        To show blocking screen when time runs out
                      </p>
                    </div>
                  </div>
                </motion.div>
              </div>

              <div className="mt-auto space-y-3">
                <Button
                  onClick={nextStep}
                  className="w-full bg-gradient-to-r from-purple-600 to-violet-600 hover:from-purple-700 hover:to-violet-700 text-white py-6 rounded-2xl shadow-xl shadow-purple-500/20"
                >
                  Grant Permissions
                </Button>
                <Button
                  onClick={nextStep}
                  variant="ghost"
                  className="w-full text-gray-500 hover:text-white hover:bg-white/5"
                >
                  Skip for now
                </Button>
              </div>
            </motion.div>
          )}
        </AnimatePresence>
      </div>
    </div>
  );
}