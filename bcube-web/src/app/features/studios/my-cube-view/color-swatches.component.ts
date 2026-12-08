import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';
import { Rgb, SWATCHES, rgbToHex } from './light-profile';

/** The colour chips of the Govee Home app. */
@Component({
  selector: 'app-color-swatches',
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    @for (swatch of swatches; track swatch.name) {
      <button type="button" [style.background]="toHex(swatch.color)" [attr.aria-label]="swatch.name"
        [title]="swatch.name" [attr.aria-pressed]="isSelected(swatch.color)"
        (click)="picked.emit(swatch.color)"></button>
    }
  `,
  styles: `
    :host { display: flex; flex-wrap: wrap; gap: var(--space-2); }
    button {
      width: 2.4rem;
      height: 2.4rem;
      padding: 0;
      border: 2px solid var(--bcube-line-soft);
      border-radius: var(--radius-sm);
      cursor: pointer;
    }
    button[aria-pressed="true"] { border-color: var(--bcube-text); box-shadow: var(--state-focus-ring); }
  `
})
export class ColorSwatchesComponent {
  readonly selected = input<Rgb[]>([]);
  readonly picked = output<Rgb>();

  readonly swatches = SWATCHES;
  readonly toHex = rgbToHex;

  isSelected(color: Rgb): boolean {
    return this.selected().some(other => rgbToHex(other) === rgbToHex(color));
  }
}
