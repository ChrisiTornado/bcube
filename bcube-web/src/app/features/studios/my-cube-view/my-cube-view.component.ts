import { HttpErrorResponse } from '@angular/common/http';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { ChangeDetectionStrategy, Component, OnInit, computed, effect, inject, signal } from '@angular/core';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { MessageService } from 'primeng/api';
import { ButtonModule } from 'primeng/button';
import { AuthService } from '@core/services/auth.service';
import {
  DEFAULT_LIGHT_PROFILE, LIGHT_LIMITS, LightMode, LightProfile, Rgb, SCENES, describeKelvin, hasGoveeCommand, hexToRgb,
  previewSequence, rgbToHex
} from './light-profile';
import { LightProfileService } from './light-profile.service';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { catchError, forkJoin, of } from 'rxjs';
import { ColorSwatchesComponent } from './color-swatches.component';
import { StudioPreviewComponent } from './studio-preview.component';

@Component({
  selector: 'app-my-cube-view',
  imports: [ButtonModule, RouterLink, ColorSwatchesComponent, StudioPreviewComponent, LoadingSpinnerComponent],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './my-cube-view.component.html',
  styleUrl: './my-cube-view.component.css'
})
export class MyCubeViewComponent implements OnInit {
  private readonly auth = inject(AuthService);
  private readonly profiles = inject(LightProfileService);
  private readonly messages = inject(MessageService);
  private readonly route = inject(ActivatedRoute);
  readonly router = inject(Router);

  /** The strip's ranges; from the server's rules once loaded. */
  limits: { brightness: { min: number; max: number; step: number }; colorTem: { min: number; max: number; step: number } } = LIGHT_LIMITS;
  readonly scenes = SCENES;
  readonly modes: { id: LightMode; label: string; icon: string }[] = [
    { id: 'white', label: $localize`Weiß`, icon: 'pi pi-sun' },
    { id: 'color', label: $localize`Farbe`, icon: 'pi pi-palette' },
    { id: 'scene', label: $localize`Szene`, icon: 'pi pi-star' }
  ];
  /** What the controls show right now. */
  readonly profile = signal<LightProfile>(DEFAULT_LIGHT_PROFILE);
  /** Last saved state; the save button is only active when the controls differ from it. */
  private readonly saved = signal<LightProfile>(DEFAULT_LIGHT_PROFILE);
  /** A profile the studio proposes. Stays null until something can actually suggest one. */
  readonly suggestion = signal<LightProfile | null>(null);
  /** Guests may try the preview, but a profile belongs to an account. */
  isGuest = true;
  /** Until the rules (and the own profile) are in: a spinner, not the default white for a moment. */
  readonly loading = signal(true);

  readonly dirty = computed(() => JSON.stringify(this.profile()) !== JSON.stringify(this.saved()));
  readonly isOff = computed(() => this.profile().brightness === 0);
  readonly hex = computed(() => rgbToHex(this.profile().color));
  readonly hasCommand = computed(() => hasGoveeCommand(this.profile().mode));
  private readonly sequence = computed(() => previewSequence(this.profile()));
  /** Position in a scene's colour sequence. */
  private readonly step = signal(0);
  readonly lightColor = computed(() => {
    const { colors } = this.sequence();
    return colors[this.step() % colors.length];
  });
  readonly fadeMs = computed(() => Math.round(this.sequence().intervalMs * 0.8) || 200);
  /** How strongly the strip lights the preview. */
  readonly level = computed(() => this.isOff() ? 0 : 0.2 + 0.8 * (this.profile().brightness / 100));
  readonly summary = computed(() => {
    if (this.isOff()) {
      return $localize`Licht aus`;
    }

    const profile = this.profile();
    const tone = {
      white: () => `${describeKelvin(profile.colorTem)} · ${profile.colorTem} K`,
      color: () => $localize`Farbe ${this.hex().toUpperCase()}:toUpperCase:`,
      scene: () => $localize`Szene ${SCENES.find(scene => scene.id === profile.scene)!.name}:name:`
    }[profile.mode]();
    return $localize`${tone}:tone: · ${profile.brightness}:brightness: % Helligkeit`;
  });

  constructor() {
    effect(onCleanup => {
      const { colors, intervalMs } = this.sequence();
      const still = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      if (intervalMs && colors.length > 1 && !still && !this.isOff()) {
        const timer = setInterval(() => this.step.update(step => step + 1), intervalMs);
        onCleanup(() => clearInterval(timer));
      }
    });
  }

  ngOnInit(): void {
    this.isGuest = !this.auth.isAuthenticated();

    forkJoin({
      // Without the rules the built-in ranges stay.
      rules: this.profiles.rules().pipe(catchError(() => of(null))),
      profile: this.isGuest ? of(null) : this.profiles.load().pipe(catchError(() => {
        this.messages.add({ key: 'main', severity: 'warn', summary: $localize`Nicht geladen`, detail: $localize`Dein Lichtprofil konnte nicht geladen werden.` });
        return of(null);
      }))
    }).subscribe(({ rules, profile }) => {
      if (rules) {
        this.limits = {
          brightness: { min: rules.brightnessMin, max: rules.brightnessMax, step: 1 },
          colorTem: { min: rules.colorTemMin, max: rules.colorTemMax, step: 1 }
        };
        if (this.isGuest) this.apply(rules.defaults, true);
      }
      if (profile) this.apply(profile, true);
      this.loading.set(false);
    });

    if (this.route.snapshot.queryParamMap.has('suggestion')) {
      this.suggestion.set(this.profiles.mockSuggestion());
    }
  }

  update(change: Partial<LightProfile>): void {
    this.profile.update(profile => ({ ...profile, ...change }));
  }

  numberOf(event: Event): number {
    return Number((event.target as HTMLInputElement).value);
  }

  textOf(event: Event): string {
    return (event.target as HTMLInputElement).value;
  }

  rgbOf(event: Event): Rgb {
    return hexToRgb(this.textOf(event));
  }

  save(): void {
    if (this.isGuest) {
      return;
    }

    this.profiles.save(this.profile()).subscribe({
      next: stored => {
        this.saved.set(stored);
        this.messages.add({
          key: 'main',
          severity: 'success',
          summary: $localize`Gespeichert`,
          detail: $localize`Dein Lichtprofil ist gespeichert, in der App und im Web.`
        });
      },
      error: (e: HttpErrorResponse) => this.messages.add({
        key: 'main', severity: 'error', summary: $localize`Fehler`,
        detail: extractErrorMessage(e, $localize`Das Lichtprofil konnte nicht gespeichert werden.`)
      })
    });
  }

  /** Takes over the suggested values; saving them stays an explicit step. */
  acceptSuggestion(): void {
    const suggestion = this.suggestion();
    if (suggestion) {
      this.apply(suggestion, false);
      this.suggestion.set(null);
    }
  }

  rejectSuggestion(): void {
    this.suggestion.set(null);
  }

  private apply(profile: LightProfile, isSaved: boolean): void {
    this.profile.set(profile);
    if (isSaved) {
      this.saved.set(profile);
    }
  }
}
