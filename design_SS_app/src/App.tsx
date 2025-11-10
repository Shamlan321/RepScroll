import { WelcomeScreen } from './components/WelcomeScreen';
import { PermissionsScreen } from './components/PermissionsScreen';
import { SetupScreen } from './components/SetupScreen';
import { DashboardScreen } from './components/DashboardScreen';
import { ExerciseScreen } from './components/ExerciseScreen';
import { BlockOverlayScreen } from './components/BlockOverlayScreen';
import { SettingsScreen } from './components/SettingsScreen';
import { StatsScreen } from './components/StatsScreen';

export default function App() {
  return (
    <div className="min-h-screen bg-[#1A1A1A] p-8">
      <div className="max-w-[1680px] mx-auto">
        <div className="mb-8 text-center">
          <h1 className="text-5xl text-white mb-3" style={{ fontFamily: 'Raleway', fontWeight: 800 }}>
            RepScroll
          </h1>
          <p className="text-xl text-gray-400" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>
            8 Mobile App Screens • 393x852px
          </p>
        </div>
        
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-8 place-items-center">
          <div className="flex flex-col items-center gap-3">
            <WelcomeScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 1: Welcome</span>
          </div>
          
          <div className="flex flex-col items-center gap-3">
            <PermissionsScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 2: Permissions</span>
          </div>
          
          <div className="flex flex-col items-center gap-3">
            <SetupScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 3: Setup</span>
          </div>
          
          <div className="flex flex-col items-center gap-3">
            <DashboardScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 4: Dashboard</span>
          </div>
          
          <div className="flex flex-col items-center gap-3">
            <ExerciseScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 5: Exercise</span>
          </div>
          
          <div className="flex flex-col items-center gap-3">
            <BlockOverlayScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 6: Block Overlay</span>
          </div>
          
          <div className="flex flex-col items-center gap-3">
            <SettingsScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 7: Settings</span>
          </div>
          
          <div className="flex flex-col items-center gap-3">
            <StatsScreen />
            <span className="text-gray-400 text-sm" style={{ fontFamily: 'Raleway', fontWeight: 600 }}>Screen 8: Stats</span>
          </div>
        </div>
      </div>
    </div>
  );
}
