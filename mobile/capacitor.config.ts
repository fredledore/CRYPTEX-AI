import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.cryptexai.app',
  appName: 'CRYPTEX AI',
  webDir: 'www',
  android: { allowMixedContent: false },
  plugins: {
    StatusBar: {
      overlaysWebView: false,
      backgroundColor: '#080914',
      style: 'LIGHT'
    }
  }
};

export default config;
