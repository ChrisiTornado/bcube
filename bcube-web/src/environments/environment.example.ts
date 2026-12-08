// Template only - lists every variable the frontend reads. Copy to environment.ts (git-ignored)
// and fill in the values:
//   cp src/environments/environment.example.ts src/environments/environment.ts
//
// API paths are relative/same-origin (e.g. '/api/auth'): proxy.conf.json (ng serve), nginx.conf
// (docker) and the Kubernetes Ingress route each path straight to the service that owns it.
export const environment = {
  adminApiUrl: '/api/admin/users',            // same everywhere (proxy / ingress)
  userApiUrl: '/api/users',             // same everywhere (proxy / ingress)
  authUrl: '/api/auth',                // same everywhere (proxy / ingress)
  oauthGoogleUrl: '/oauth2/authorization/google',         // same everywhere (proxy / ingress)
  bookingApiUrl: '/api/bookings',          // same everywhere (proxy / ingress)
  studioApiUrl: '/api/studios',           // same everywhere (proxy / ingress)
  adminStudioApiUrl: '/api/admin/studios',      // same everywhere (proxy / ingress)
  accessApiUrl: '/api/access',           // same everywhere (proxy / ingress)
  paymentApiUrl: '/api/payments',          // same everywhere (proxy / ingress)
  adminPaymentApiUrl: '/api/admin/payments',     // same everywhere (proxy / ingress)
  stripePublishableKey: '',   // Stripe publishable key (pk_test_... / pk_live_...)
  mapboxToken: '',                  // Mapbox public access token (pk.ey...)
  appleServicesId: ''               // Sign in with Apple: the web Services ID (e.g. at.bcube.web); empty = no Apple button
};
