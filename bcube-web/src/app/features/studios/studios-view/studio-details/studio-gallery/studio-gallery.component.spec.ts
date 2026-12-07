import { ComponentFixture, TestBed } from '@angular/core/testing';
import { StudioGalleryComponent } from './studio-gallery.component';
import { Studio } from '@models/studio.model';

describe('StudioGalleryComponent', () => {
  let component: StudioGalleryComponent;
  let fixture: ComponentFixture<StudioGalleryComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [StudioGalleryComponent]
    }).compileComponents();

    fixture = TestBed.createComponent(StudioGalleryComponent);
    component = fixture.componentInstance;
  });

  it('should create', () => {
    fixture.detectChanges();
    expect(component).toBeTruthy();
  });

  describe('galleryImages', () => {
    it('returns an empty gallery when there is no studio', () => {
      component.studio = null;
      expect(component.galleryImages).toEqual([]);
    });

    it('shows only the uploaded images, never padded with stock photos', () => {
      component.studio = { id: 1, imageGalleryBase64: ['abc123'] } as Studio;

      const images = component.galleryImages;
      expect(images.length).toBe(1);
      expect(images[0]).toBe('data:image/jpeg;base64,abc123');
    });

    it('does not double-prefix an already data-URI-formatted image', () => {
      component.studio = { id: 1, imageGalleryBase64: ['data:image/png;base64,abc123'] } as Studio;
      expect(component.galleryImages[0]).toBe('data:image/png;base64,abc123');
    });

    it('falls back to imageBase64 when imageGalleryBase64 is empty', () => {
      component.studio = { id: 1, imageGalleryBase64: [] as string[], imageBase64: 'solo123' } as Studio;
      expect(component.galleryImages[0]).toBe('data:image/jpeg;base64,solo123');
    });

    it('shows a featured image and at most 4 more, even when more are stored', () => {
      component.studio = {
        id: 1,
        imageGalleryBase64: ['a', 'b', 'c', 'd', 'e', 'f']
      } as Studio;

      expect(component.featuredGalleryImage).toBe('data:image/jpeg;base64,a');
      expect(component.secondaryGalleryImages.length).toBe(4);
    });
  });

  describe('featuredGalleryImage / secondaryGalleryImages', () => {
    it('splits the gallery into the featured first image and the rest', () => {
      component.studio = { id: 1, imageGalleryBase64: ['a', 'b', 'c'] } as Studio;

      expect(component.featuredGalleryImage).toBe(component.galleryImages[0]);
      expect(component.secondaryGalleryImages).toEqual(component.galleryImages.slice(1, 5));
      expect(component.secondaryGalleryImages.length).toBe(2);
    });
  });

  describe('overlay', () => {
    it('showAdjacentImage wraps around at both ends of the gallery', () => {
      component.studio = { id: 1, imageGalleryBase64: ['a', 'b', 'c'] } as Studio;
      const [first, , last] = component.galleryImages;
      component.showOverlay(first);

      component.showAdjacentImage(-1);
      expect(component.overlayImage).toBe(last);

      component.showAdjacentImage(1);
      expect(component.overlayImage).toBe(first);
    });

    it('showOverlay sets the image and makes the overlay visible', () => {
      component.showOverlay('data:image/png;base64,xyz');

      expect(component.overlayVisible).toBeTrue();
      expect(component.overlayImage).toBe('data:image/png;base64,xyz');
    });

    it('hideOverlay clears the image and hides the overlay', () => {
      component.showOverlay('data:image/png;base64,xyz');
      component.hideOverlay();

      expect(component.overlayVisible).toBeFalse();
      expect(component.overlayImage).toBeNull();
    });
  });
});
