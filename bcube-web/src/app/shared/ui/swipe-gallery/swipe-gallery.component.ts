import { ChangeDetectionStrategy, Component, input, output, signal } from '@angular/core';

/**
 * Photos you swipe through (phone views): they snap into place, a counter and dots show where you
 * are ("2 / 5" in the corner, no further hints). The size
 * comes from the host (`aspect-ratio` / `height`), the pictures fill it.
 */
@Component({
  selector: 'app-swipe-gallery',
  templateUrl: './swipe-gallery.component.html',
  styleUrl: './swipe-gallery.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class SwipeGalleryComponent {
  readonly images = input.required<string[]>();
  /** Name of what the photos show; the alt text is "<alt> <number>". */
  readonly alt = input('');
  readonly imageClick = output<number>();
  readonly imageError = output<{ event: Event; index: number }>();

  protected readonly current = signal(0);
  protected onScroll(track: HTMLElement): void {
    const index = Math.round(track.scrollLeft / Math.max(track.clientWidth, 1));
    this.current.set(index);
  }
}
