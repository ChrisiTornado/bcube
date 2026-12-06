// Template only - lists every variable the frontend reads. Copy to environment.ts (git-ignored)
// and fill in the values:
//   cp src/environments/environment.example.ts src/environments/environment.ts
//
// API paths are relative/same-origin (e.g. '/api/auth'): proxy.conf.json (ng serve), nginx.conf
// (docker) and the Kubernetes Ingress route each path straight to the service that owns it.
export const environment = {
  adminApiUrl: '',            // e.g. '/api/admin/users'
  userApiUrl: '',             // e.g. '/api/users'
  authUrl: '',                // e.g. '/api/auth'
  oauthGoogleUrl: '',         // e.g. '/oauth2/authorization/google'
  bookingApiUrl: '',          // e.g. '/api/bookings'
  studioApiUrl: '',           // e.g. '/api/studios'
  adminStudioApiUrl: '',      // e.g. '/api/admin/studios'
  accessApiUrl: '',           // e.g. '/api/access'
  paymentApiUrl: '',          // e.g. '/api/payments'
  adminPaymentApiUrl: '',     // e.g. '/api/admin/payments'
  stripePublishableKey: '',   // Stripe publishable key (pk_test_... / pk_live_...)
  mapboxToken: ''                   // Mapbox public access token (pk.ey...)
};
