import { useState } from 'react';
import { motion } from 'motion/react';
import { OnboardingFlow } from './components/OnboardingFlow';
import { Dashboard } from './components/Dashboard';
import { AppSelection } from './components/AppSelection';
import { PushupCamera } from './components/PushupCamera';
import { PushupCompletion } from './components/PushupCompletion';
import { BlockingOverlay } from './components/BlockingOverlay';
import { Settings } from './components/Settings';
import { StatsProgress } from './components/StatsProgress';

const screens = [
  { id: 'onboarding-1', title: 'Onboarding - Problem', component: OnboardingFlow, step: 1 },
  { id: 'onboarding-2', title: 'Onboarding - Solution', component: OnboardingFlow, step: 2 },
  { id: 'onboarding-3', title: 'Onboarding - Permissions', component: OnboardingFlow, step: 3 },
  { id: 'dashboard', title: 'Dashboard', component: Dashboard },
  { id: 'app-selection', title: 'App Selection', component: AppSelection },
  { id: 'pushup-camera', title: 'Pushup Camera', component: PushupCamera },
  { id: 'completion', title: 'Completion', component: PushupCompletion },
  { id: 'blocking', title: 'Blocking Overlay', component: BlockingOverlay },
  { id: 'settings', title: 'Settings', component: Settings },
  { id: 'stats', title: 'Statistics', component: StatsProgress },
];

export default function App() {
  const [selectedScreen, setSelectedScreen] = useState<string | null>(null);

  return (
    <div className="min-h-screen bg-gradient-to-br from-gray-950 via-purple-950 to-gray-950">
      {/* Header */}
      <div className="relative overflow-hidden border-b border-white/5">
        <div className="absolute inset-0 bg-gradient-to-r from-purple-600/10 via-violet-600/10 to-purple-600/10" />
        <div className="relative max-w-7xl mx-auto px-6 py-16 text-center">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            className="inline-block mb-4 px-4 py-2 rounded-full bg-purple-500/10 border border-purple-500/20"
          >
            <span className="text-purple-300 text-sm">Mobile App Design Showcase</span>
          </motion.div>
          <motion.h1
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.1 }}
            className="text-white text-5xl mb-4"
          >
            RepScroll
          </motion.h1>
          <motion.p
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.2 }}
            className="text-gray-400 text-xl max-w-2xl mx-auto"
          >
            Earn your social media time with pushups. A complete mobile app design system with dark purple gradients and modern UI.
          </motion.p>
        </div>
      </div>

      {/* Screen Collection */}
      <div className="max-w-7xl mx-auto px-6 py-16">
        <motion.div
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          transition={{ delay: 0.3 }}
          className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-8"
        >
          {screens.map((screen, index) => (
            <motion.div
              key={screen.id}
              initial={{ opacity: 0, y: 50 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.4 + index * 0.05 }}
              className="group cursor-pointer"
              onClick={() => setSelectedScreen(screen.id)}
            >
              <div className="relative">
                {/* Phone Frame */}
                <div className="relative aspect-[9/19.5] bg-gradient-to-br from-gray-900 via-gray-800 to-gray-900 rounded-[3rem] p-3 shadow-2xl border border-gray-700/50 overflow-hidden">
                  {/* Notch */}
                  <div className="absolute top-0 left-1/2 -translate-x-1/2 w-32 h-6 bg-black rounded-b-3xl z-20" />
                  
                  {/* Screen */}
                  <div className="relative h-full bg-black rounded-[2.5rem] overflow-hidden">
                    <div className="absolute inset-0 scale-[0.99] origin-center">
                      <ScreenWrapper 
                        screenId={screen.id} 
                        step={screen.step}
                      />
                    </div>
                  </div>

                  {/* Shine effect on hover */}
                  <div className="absolute inset-0 bg-gradient-to-br from-white/0 via-white/5 to-white/0 opacity-0 group-hover:opacity-100 transition-opacity duration-500 rounded-[3rem] pointer-events-none" />
                </div>

                {/* Screen Title */}
                <motion.div
                  className="mt-4 text-center"
                  initial={{ opacity: 0 }}
                  animate={{ opacity: 1 }}
                  transition={{ delay: 0.5 + index * 0.05 }}
                >
                  <h3 className="text-gray-300 mb-1">{screen.title}</h3>
                  <div className="text-purple-400 text-sm">Tap to expand</div>
                </motion.div>
              </div>
            </motion.div>
          ))}
        </motion.div>
      </div>

      {/* Full Screen Modal */}
      {selectedScreen && (
        <motion.div
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          className="fixed inset-0 z-50 bg-black/90 backdrop-blur-xl flex items-center justify-center p-8"
          onClick={() => setSelectedScreen(null)}
        >
          <motion.div
            initial={{ scale: 0.8, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            exit={{ scale: 0.8, opacity: 0 }}
            className="relative w-full max-w-md aspect-[9/19.5]"
            onClick={(e) => e.stopPropagation()}
          >
            {/* Close Button */}
            <button
              onClick={() => setSelectedScreen(null)}
              className="absolute -top-12 right-0 text-white/60 hover:text-white text-sm"
            >
              Press ESC or click outside to close
            </button>

            {/* Phone Frame */}
            <div className="relative h-full bg-gradient-to-br from-gray-900 via-gray-800 to-gray-900 rounded-[3rem] p-3 shadow-2xl border border-gray-700/50">
              <div className="absolute top-0 left-1/2 -translate-x-1/2 w-32 h-6 bg-black rounded-b-3xl z-20" />
              <div className="relative h-full bg-black rounded-[2.5rem] overflow-hidden">
                <ScreenWrapper 
                  screenId={selectedScreen} 
                  step={screens.find(s => s.id === selectedScreen)?.step}
                />
              </div>
            </div>
          </motion.div>
        </motion.div>
      )}
    </div>
  );
}

function ScreenWrapper({ screenId, step }: { screenId: string; step?: number }) {
  const props = {
    navigateTo: () => {},
    onComplete: () => {},
    selectedApps: ['Instagram', 'Twitter'],
    setSelectedApps: () => {},
    pushupsCompleted: 42,
    timeEarned: 126,
    blockedApp: 'Instagram',
    appName: 'Instagram',
    pushupsToday: 42,
  };

  switch (screenId) {
    case 'onboarding-1':
      return <OnboardingFlow {...props} initialStep={1} />;
    case 'onboarding-2':
      return <OnboardingFlow {...props} initialStep={2} />;
    case 'onboarding-3':
      return <OnboardingFlow {...props} initialStep={3} />;
    case 'dashboard':
      return <Dashboard {...props} />;
    case 'app-selection':
      return <AppSelection {...props} />;
    case 'pushup-camera':
      return <PushupCamera {...props} />;
    case 'completion':
      return <PushupCompletion {...props} />;
    case 'blocking':
      return <BlockingOverlay {...props} />;
    case 'settings':
      return <Settings {...props} />;
    case 'stats':
      return <StatsProgress {...props} />;
    default:
      return <Dashboard {...props} />;
  }
}
