# Bonde Mobile deployment configuration

The single cross-project rollout checklist and current verification results are maintained in the [Backend deployment audit](https://github.com/Bonde-Technologies/Bonde-Backend/blob/main/docs/deployment/README.md).

- Deployment source: `Bonde-Technologies/Bonde-Mobile`.
- Preserved original: `pappycoder/Bonde-Mobile`. Reviewed `staging` and `main` changes are synchronized to both repositories; this is not a background GitHub-to-GitHub mirror.
- Staging selects Preview configuration; main selects the approved pre-release sandbox configuration.
- Private `.env.vercel.json` values stay outside Git and deployment uploads.
- Mobile signing, store distribution and deferred provider acceptance remain deferred.
- GitHub staging/main environments contain only public build settings and are restricted to the matching branches. No Vercel application or production signing setup is created.
