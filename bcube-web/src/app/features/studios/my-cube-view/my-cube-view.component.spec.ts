import { TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { provideRouter } from '@angular/router';
import { MessageService } from 'primeng/api';

import { MyCubeViewComponent } from './my-cube-view.component';
import { DEFAULT_LIGHT_PROFILE, hexToRgb, kelvinToRgb, previewSequence, rgbToHex, toGoveeCommands } from './light-profile';

describe('MyCubeViewComponent', () => {
  function create() {
    TestBed.configureTestingModule({
      imports: [MyCubeViewComponent],
      providers: [provideHttpClient(withXhr()), provideRouter([]), MessageService]
    });
    const fixture = TestBed.createComponent(MyCubeViewComponent);
    fixture.detectChanges();
    return fixture;
  }

  function signIn(): void {
    const payload = btoa(JSON.stringify({ exp: 4102444800 }));
    localStorage.setItem('auth_token', `header.${payload}.signature`);
    localStorage.setItem('auth_user', JSON.stringify({ id: 7, role: 'USER' }));
  }

  beforeEach(() => localStorage.clear());

  it('saves the profile for the signed-in user', () => {
    signIn();
    const component = create().componentInstance;
    expect(component.dirty()).toBeFalse();

    component.update({ brightness: 30, mode: 'color', color: { r: 0, g: 0, b: 255 } });
    expect(component.dirty()).toBeTrue();
    component.save();

    expect(component.dirty()).toBeFalse();
    expect(JSON.parse(localStorage.getItem('mock_light_profile_v2_7')!)).toEqual(component.profile());
  });

  it('lets guests try the preview without storing anything', () => {
    const component = create().componentInstance;

    component.update({ brightness: 10 });
    component.save();

    expect(component.isGuest).toBeTrue();
    expect(localStorage.length).toBe(0);
  });

  it('takes over an accepted suggestion as an unsaved change', () => {
    signIn();
    const component = create().componentInstance;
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

  it('falls back to white for a stored profile with a removed mode', () => {
    signIn();
    localStorage.setItem('mock_light_profile_v2_7', JSON.stringify({ ...DEFAULT_LIGHT_PROFILE, mode: 'music' }));

    expect(create().componentInstance.profile().mode).toBe('white');
  });

  it('turns warm temperatures reddish and cool ones nearly white', () => {
    const [warmRed, , warmBlue] = kelvinToRgb(2000);
    const [coolRed, , coolBlue] = kelvinToRgb(6500);

    expect(warmRed - warmBlue).toBeGreaterThan(100);
    expect(coolRed - coolBlue).toBeLessThan(10);
  });
});
