# Escargo – Demo Garage website and dashboard

**Live website:** https://demo-garage-ie.netlify.app  
**Staff dashboard:** https://demo-garage-ie.netlify.app/dashboard.html

Static site hosted on Netlify (`demo-garage-ie.netlify.app`) with data in the Supabase project **Escargo**.

- `index.html` – public garage website (Irish reg quote, services, tyres, NCT date check, contact form → `garage_enquiries`).
- `dashboard.html` – staff dashboard (sign in / create account, overview, bookings, customers, services, enquiries, team).
- `supabase.js` – vendored `@supabase/supabase-js` v2 UMD build.
- `supabase/schema.sql` – tables, row-level security and functions used by the site.

## Deploy
No build step. Deploy the repo root as the publish directory on Netlify.

## Notes
- The Supabase URL and publishable key are in both HTML files. The publishable key is safe to expose; access is enforced by row-level security.
- Anyone can create a dashboard account; the first account becomes owner.
- In Supabase → Authentication → URL Configuration, the Site URL should be the dashboard URL so email links land there.
