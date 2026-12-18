export default class FlClashCore {
  static invokeMethod(method: string, payload: string): string;
  static invokeMethodAsync(method: string, payload: string): Promise<string>;
  static initCore(homeDir: string): boolean;
  static setSocketProtector(callback?: (reqId: number, fd: number) => void): boolean;
  static completeProtect(reqId: number, ok: boolean): void;
  static startTun(fd: number, configJson: string): boolean;
  static stopTun(): void;
  static isCoreLoaded(): boolean;
  static getLastError(): string;
}
