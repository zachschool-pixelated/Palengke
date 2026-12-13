# Optimization backlog

These are follow-up opportunities identified from the current app structure.
They are not included in the Cloudinary integration.

1. **Cache stall and location data.** Cache the stall board and PSGC results,
   show cached data while refreshing, and consider paginating Firestore reads
   if the catalog grows.
2. **Reduce board search work and rebuilds.** Debounce search input, avoid
   normalizing every stall on each keystroke, and narrow Provider rebuilds to
   the widgets whose state changed.
3. **Optimize displayed images.** Serve appropriately sized stall thumbnails
   and continue compressing photos on selection to reduce mobile data and
   image decode work.
4. **Scale vendor order lists.** Review query limits, pagination, and required
   Firestore indexes as order volume increases.
5. **Profile before broad tuning.** Capture Android startup, frame rendering,
   memory, and app-size baselines with Flutter tooling, then prioritize
   measured bottlenecks.
