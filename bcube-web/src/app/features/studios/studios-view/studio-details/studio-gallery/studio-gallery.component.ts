import { Component, HostListener, Input, ChangeDetectionStrategy } from '@angular/core';
import { Studio } from '@models/studio.model';

/**
 * The photos of a cube. Every studio is required to have exactly 5 real images (enforced at
 * create/update time - see studio-form.util.ts), so this is exactly what the admin uploaded, never
 * padded with generic stock photos to reach a target count.
 */
export function studioGalleryImages(studio: Studio | null): string[] {
  if (!studio) {
    return [];
  }

  const normalize = (value: string) => (value.startsWith('data:image') ? value : `data:image/jpeg;base64,${value}`);
  const gallery = studio.imageGalleryBase64?.filter(Boolean) ?? [];
  if (gallery.length > 0) {
    return gallery.map(normalize);
  }

  return studio.imageBase64 ? [normalize(studio.imageBase64)] : [];
}

@Component({
    selector: 'app-studio-gallery',
    imports: [],
    templateUrl: './studio-gallery.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './studio-gallery.component.css'
})
export class StudioGalleryComponent {
  @Input() studio: Studio | null = null;

  overlayVisible = false;
  overlayImage: string | null = null;

  get galleryImages(): string[] {
    return studioGalleryImages(this.studio);
  }

  get featuredGalleryImage(): string | null {
    return this.galleryImages[0] ?? null;
  }

  get secondaryGalleryImages(): string[] {
    return this.galleryImages.slice(1, 5);
  }

  showOverlay(image: string): void {
    this.overlayImage = image;
    this.overlayVisible = true;
  }

  hideOverlay(): void {
    this.overlayVisible = false;
    this.overlayImage = null;
  }

  /** Steps through the gallery while the overlay is open, wrapping around at both ends. */
  showAdjacentImage(step: 1 | -1): void {
    const images = this.galleryImages;
    if (!this.overlayImage || images.length === 0) {
      return;
    }

    const index = images.indexOf(this.overlayImage);
    this.overlayImage = images[(index + step + images.length) % images.length];
  }

  @HostListener('document:keydown', ['$event'])
  handleKeydown(event: KeyboardEvent): void {
    if (!this.overlayVisible) {
      return;
    }

    if (event.key === 'Escape') {
      this.hideOverlay();
    } else if (event.key === 'ArrowLeft') {
      this.showAdjacentImage(-1);
    } else if (event.key === 'ArrowRight') {
      this.showAdjacentImage(1);
    }
  }
}
