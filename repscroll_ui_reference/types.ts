export enum ScreenName {
  ONBOARDING = 'ONBOARDING',
  DASHBOARD = 'DASHBOARD',
  SETTINGS = 'SETTINGS',
  PUSHUP_TRACKER = 'PUSHUP_TRACKER',
  BLOCKED = 'BLOCKED'
}

export interface AppStat {
  id: string;
  name: string;
  icon: string;
  usageMinutes: number;
  blocked: boolean;
}

export interface UserStats {
  minutesAvailable: number;
  totalPushups: number;
  streakDays: number;
  dailyGoal: number;
}