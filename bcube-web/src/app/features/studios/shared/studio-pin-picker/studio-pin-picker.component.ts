import { ChangeDetectionStrategy, ChangeDetectorRef, Component, ElementRef, Input, NgZone, OnDestroy, OnInit, ViewChild } from '@angular/core';
import { FormGroup } from '@angular/forms';
import { DecimalPipe } from '@angular/common';
import { ButtonModule } from 'primeng/button';
import type * as MapboxGl from 'mapbox-gl';
import { environment } from '@environments/environment';

/**
 * "Position auf der Karte" in the studio form (like the app): a click on the map places the pin
 * (form: latitude, longitude, pinMoved). Without a placed pin studio-service geocodes the address.
 * The map (mapbox-gl, its own chunk) loads only when the admin opens it.
 */
@Component({
  selector: 'app-studio-pin-picker',
  imports: [ButtonModule, DecimalPipe],
  templateUrl: './studio-pin-picker.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './studio-pin-picker.component.css'
})
export class StudioPinPickerComponent implements OnInit, OnDestroy {
  @Input({ required: true }) form!: FormGroup;
  @Input() editing = false;

  /** Vienna, when the cube has no position yet. */
  private readonly defaultCenter: [number, number] = [16.3738, 48.2082];
  private map: MapboxGl.Map | null = null;
  private marker: MapboxGl.Marker | null = null;
  private mapboxgl: typeof MapboxGl | null = null;
  private original: { latitude: number | null; longitude: number | null } = { latitude: null, longitude: null };
  mapUnavailable = !environment.mapboxToken;
  mapOpen = false;

  @ViewChild('surface', { read: ElementRef }) private surface?: ElementRef<HTMLDivElement>;

  constructor(private ngZone: NgZone, private changeDetector: ChangeDetectorRef) { }

  get latitude(): number | null { return this.form.value.latitude ?? null; }
  get longitude(): number | null { return this.form.value.longitude ?? null; }
  get pinMoved(): boolean { return !!this.form.value.pinMoved; }

  ngOnInit(): void {
    this.original = { latitude: this.latitude, longitude: this.longitude };
  }

  openMap(): void {
    this.mapOpen = true;
    this.changeDetector.detectChanges();
    if (!this.surface) return;
    const surface = this.surface.nativeElement;
    import('mapbox-gl').then(module => {
      if (!this.surface) return;
      // CommonJS package: the API is on `default` in the production build (see studio-map).
      this.mapboxgl = ((module as unknown as { default?: typeof MapboxGl }).default ?? module) as typeof MapboxGl;
      this.ngZone.runOutsideAngular(() => this.initMap(surface));
    }).catch(() => this.mapUnavailable = true);
  }

  ngOnDestroy(): void {
    this.map?.remove();
    this.map = null;
  }

  /** Back to the position from the address (or the stored one when editing). */
  resetPin(): void {
    this.form.patchValue({ ...this.original, pinMoved: false });
    this.showMarker();
  }

  /** Sets the pin as if the map was clicked (also used by tests). */
  placePin(latitude: number, longitude: number): void {
    this.form.patchValue({ latitude, longitude, pinMoved: true });
    this.showMarker();
  }

  private initMap(surface: HTMLDivElement): void {
    const mapboxgl = this.mapboxgl!;
    const hasPosition = this.latitude != null && this.longitude != null;
    this.map = new mapboxgl.Map({
      accessToken: environment.mapboxToken,
      container: surface,
      style: 'mapbox://styles/mapbox/streets-v12',
      center: hasPosition ? [this.longitude!, this.latitude!] : this.defaultCenter,
      zoom: hasPosition ? 15 : 11
    });
    // The dialog may still be animating its size when the map is created.
    this.map.on('load', () => this.map?.resize());
    this.map.on('click', event => this.ngZone.run(() => this.placePin(event.lngLat.lat, event.lngLat.lng)));
    this.showMarker();
  }

  private showMarker(): void {
    if (!this.map || !this.mapboxgl) return;
    if (this.latitude == null || this.longitude == null) {
      this.marker?.remove();
      this.marker = null;
      return;
    }
    this.marker ??= new this.mapboxgl.Marker({ color: '#111111' }).setLngLat([this.longitude, this.latitude]).addTo(this.map);
    this.marker.setLngLat([this.longitude, this.latitude]);
  }
}
