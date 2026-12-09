// Small document store on top of one Supabase table ("docs").
// It keeps the same calls the portal already uses:
//   db.collection("clients").doc(id).set/update/delete
//   db.collection("clients").add(data)
//   db.collection("checks").where("clientId","==",id).onSnapshot(cb)
// Every document is a row: (collection, id, data jsonb).
(function () {
  function makeDb(sb) {
    const newId = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 10);
    const watchers = new Map(); // collection -> Set of refresh functions
    const channels = new Map();

    function listen(collection, refresh) {
      if (!watchers.has(collection)) watchers.set(collection, new Set());
      watchers.get(collection).add(refresh);
      if (!channels.has(collection)) {
        const ch = sb
          .channel("docs-" + collection)
          .on("postgres_changes", { event: "*", schema: "public", table: "docs", filter: "collection=eq." + collection },
            () => (watchers.get(collection) || []).forEach((f) => f()))
          .subscribe();
        channels.set(collection, ch);
      }
      return () => watchers.get(collection).delete(refresh);
    }
    // Writes from this tab refresh right away instead of waiting for realtime.
    const poke = (collection) => (watchers.get(collection) || []).forEach((f) => f());

    function query(collection, filter) {
      return {
        where(field, op, value) {
          if (op !== "==") throw new Error("Only == is supported");
          return query(collection, { field, value });
        },
        onSnapshot(next, onError) {
          let alive = true;
          const load = async () => {
            let q = sb.from("docs").select("id,data").eq("collection", collection);
            if (filter) q = q.eq("data->>" + filter.field, String(filter.value));
            const { data, error } = await q;
            if (!alive) return;
            if (error) { onError && onError(error); return; }
            next({ docs: data.map((r) => ({ id: r.id, data: () => r.data || {} })) });
          };
          load();
          const stop = listen(collection, load);
          return () => { alive = false; stop(); };
        },
        doc(id) {
          id = id || newId();
          const row = { collection, id };
          return {
            id,
            async set(data) {
              const { error } = await sb.from("docs").upsert({ ...row, data, updated_at: new Date().toISOString() });
              if (error) throw error; poke(collection);
            },
            async update(patch) {
              const { error } = await sb.rpc("doc_merge", { p_collection: collection, p_id: id, p_patch: patch });
              if (error) throw error; poke(collection);
            },
            async delete() {
              const { error } = await sb.from("docs").delete().match(row);
              if (error) throw error; poke(collection);
            },
          };
        },
        async add(data) {
          const ref = this.doc();
          await ref.set(data);
          return ref;
        },
      };
    }
    return { collection: (name) => query(name, null) };
  }
  window.makeDb = makeDb;
})();
