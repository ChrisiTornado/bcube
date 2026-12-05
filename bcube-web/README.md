# BcubeFrontend

Angular 22 frontend for bcube, built with PrimeNG 21.

## Development server

Run `ng serve` for a dev server. Navigate to `http://localhost:4200/`. The application will automatically reload if you change any of the source files.

`proxy.conf.json` routes the API calls to the services on their local ports (`/api/users` → `:8081`, `/api/studios` → `:8082`, `/api/bookings` → `:8083`, `/api/payments` → `:8085`, plus `/oauth2` and `/login/oauth2` for Google sign-in), so start the services you need first. There is no API gateway; `nginx.conf` holds the same routing table for the Docker image.

## Build

Run `ng build` to build the project. The build artifacts will be stored in the `dist/` directory. Use `ng build --configuration development` for a dev build with source maps.

## Running unit tests

Run `ng test` to execute the unit tests via [Karma](https://karma-runner.github.io) in watch mode with a visible Chrome window. For a single headless run (e.g. before committing), use `ng test --watch=false --browsers=ChromeHeadless`.

## Further help

To get more help on the Angular CLI use `ng help` or go check out the [Angular CLI Overview and Command Reference](https://angular.io/cli) page.
