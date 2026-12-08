import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { MessageService } from 'primeng/api';

import { MyCubeViewComponent } from './my-cube-view.component';
import { DEFAULT_LIGHT_PROFILE, hexToRgb, kelvinToRgb, previewSequence, rgbToHex, toGoveeCommands } from './light-profile';

describe('MyCubeViewComponent', () => {
  let http: HttpTestingController | undefined;

  const rules = {
    brightnessMin: 0, brightnessMax: 100, colorTemMin: 2200, colorTemMax: 6500,
    modes: ['white', 'color', 'scene'], scenes: ['sunset', 'ocean', 'forest', 'campfire'], defaults: DEFAULT_LIGHT_PROFILE
  };

  function create() {
    TestBed.configureTestingModule({
      imports: [MyCubeViewComponent],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([]), MessageService]
    });
    http = TestBed.inject(HttpTestingController);
    const fixture = TestBed.createComponent(MyCubeViewComponent);
    fixture.detectChanges();
    http!.expectOne(req => req.url.endsWith('/light-rules')).flush({ message: '', data: rules });
    return fixture;
  }

  function signIn(): void {
    const payload = btoa(JSON.stringify({ exp: 4102444800 }));
    localStorage.setItem('auth_token', `header.${payload}.signature`);
    localStorage.setItem('auth_user', JSON.stringify({ id: 7, role: 'USER' }));
  }

  beforeEach(() => {
    localStorage.clear();
    http = undefined;
  });
  afterEach(() => http?.verify());

  it('loads and saves the profile on the server for the signed-in user', () => {
    signIn();
    const component = create().componentInstance;
    http!.expectOne(req => req.method === 'GET' && req.url.endsWith('/me/light-profile'))
      .flush({ message: '', data: { profile: { ...DEFAULT_LIGHT_PROFILE, brightness: 55 }, saved: true, updatedAt: null } });
    expect(component.profile().brightness).toBe(55);
    expect(component.dirty()).toBeFalse();

    component.update({ brightness: 30, mode: 'color', color: { r: 0, g: 0, b: 255 } });
    expect(component.dirty()).toBeTrue();
    component.save();

    const put = http!.expectOne(req => req.method === 'PUT' && req.url.endsWith('/me/light-profile'));
    expect(put.request.body).toEqual(component.profile());
    put.flush({ message: '', data: { profile: put.request.body, saved: true, updatedAt: null } });
    expect(component.dirty()).toBeFalse();
  });

  it('uses the ranges from the server', () => {
    const component = create().componentInstance;
    expect(component.limits.colorTem.min).toBe(2200);
    expect(component.limits.colorTem.max).toBe(6500);
  });

  it('lets guests try the preview without storing anything', () => {
    const component = create().componentInstance;

    component.update({ brightness: 10 });
    component.save();

    expect(component.isGuest).toBeTrue();
    http!.expectNone(req => req.url.endsWith('/me/light-profile'));
  });

  it('takes over an accepted suggestion as an unsaved change', () => {
    signIn();
    const component = create().componentInstance;
    http!.expectOne(req => req.url.endsWith('/me/light-profile'))
      .flush({ message: '', data: { profile: DEFAULT_LIGHT_PROFILE, saved: false, updatedAt: null } });
    component.suggestion.set({ ...DEFAULT_LIGHT_PROFILE, brightness: 45 });

    component.acceptSuggestion();

    expect(component.profile().brightness).toBe(45);
    expect(component.dirty()).toBeTrue();
    expect(component.suggestion()).toBeNull();
  });

  it('builds the Govee commands for white and colour mode', () => {
    expect(toGoveeCommands(DEFAULT_LIGHT_PROFILE)).toEqual([
      { name: 'turn', value: 'on' },
      { name: 'brightness', value: 70 },
      { name: 'colorTem', value: 4000 }
    ]);
    expect(toGoveeCommands({ ...DEFAULT_LIGHT_PROFILE, mode: 'color' })[2])
      .toEqual({ name: 'color', value: DEFAULT_LIGHT_PROFILE.color });
  });

  it('only switches the strip off when brightness is 0', () => {
    const off = [{ name: 'turn' as const, value: 'off' as const }];

    expect(toGoveeCommands({ ...DEFAULT_LIGHT_PROFILE, brightness: 0 })).toEqual(off);
  });

  it('converts colours between the picker format and Govee RGB', () => {
    expect(rgbToHex(hexToRgb('#0a80ff'))).toBe('#0a80ff');
  });

  it('sends no colour command for scenes, which are only prepared', () => {
    const names = toGoveeCommands({ ...DEFAULT_LIGHT_PROFILE, mode: 'scene' }).map(command => command.name);

    expect(names).toEqual(['turn', 'brightness']);
  });

  it('turns warm temperatures reddish and cool ones nearly white', () => {
    const [warmRed, , warmBlue] = kelvinToRgb(2000);
    const [coolRed, , coolBlue] = kelvinToRgb(6500);

    expect(warmRed - warmBlue).toBeGreaterThan(100);
    expect(coolRed - coolBlue).toBeLessThan(10);
  });
});
