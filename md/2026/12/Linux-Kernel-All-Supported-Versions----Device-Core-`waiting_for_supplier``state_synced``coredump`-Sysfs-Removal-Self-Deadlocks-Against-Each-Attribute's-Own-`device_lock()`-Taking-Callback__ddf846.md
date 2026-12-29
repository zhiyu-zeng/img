---
title: Linux Kernel All Supported Versions -- Device Core `waiting_for_supplier`/`state_synced`/`coredump` Sysfs Removal Self-Deadlocks Against Each Attribute's Own `device_lock()`-Taking Callback
source: https://seclists.org/fulldisclosure/2026/Dec/89
source_host: seclists.org
clip_date: 2026-12-30T05:09:37+08:00
trace_id: c39ebfb7-3268-4ae1-bdad-6d8fc1c4d2c6
content_hash: ef6fdbe3d83f89ee1e5963d933d5358c633d9f3e887c2501268162c4d4740b4d
status: synced
tags: []
series: null
feed_source: Full Disclosure·漏洞披露
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44575244-d011-81e2-bcd6-ec60bec5cea7
ioc: null
---

## Full Disclosure mailing list archives

## Linux Kernel All Supported Versions -- Device Core \`waiting\_for\_supplier\`/\`state\_synced\`/\`coredump\` Sysfs Removal Self-Deadlocks Against Each Attribute's Own \`device\_lock()\`-Taking Callback

* * *

*From*: Daniel Owens via Fulldisclosure <fulldisclosure () seclists org>  
*Date*: Tue, 29 Dec 2026 13:58:15 +0000  

* * *

```ruby
The Linux kernel -- versions 6.1.0<=6.1.196, 6.6.0<=6.6.166, 6.12.0<=6.12.123, 6.18.0<=6.18.71, 7.3.0<=7.3.11, and 
7.4.0 -- device model core defines three sysfs attributes, `waiting_for_supplier`, `state_synced`, and `coredump`, 
whose `show()` and/or `store()` callback takes the owning device's `device_lock()` while a concurrent driver-core 
thread can remove at least one of those same attributes with the identical lock already held by the removing thread, so 
the attribute removal's blocking wait for every in-flight callback to return can never be satisfied by a callback that 
is itself blocked waiting for the lock the remover already holds.

Impact
A thread that reaches `device_remove_file()` -- for `waiting_for_supplier` or `state_synced` -- or 
`driver_sysfs_remove()` (for `coredump`) while already holding that device's `device_lock()` -- the ordinary condition 
of a thread inside `really_probe()`, `driver_bound()`, or `__device_release_driver()`, each of which the driver core's 
own API contract, enforced by every real caller through `__device_driver_lock()`, requires to run under said lock -- 
can never return if, at that same moment, another thread is inside the attribute's own `show()` or `store()` callback 
waiting on the identical `dev->mutex`.  Both threads then block permanently -- the remover inside `kernfs`'s 
active-reference drain, the reader or writer inside `device_lock()`.

```

> ```javascript
> From an attack-surface standpoint, the read-side paths (`waiting_for_supplier_show()` across all affected versions and 
> `state_synced_show()` from 6.1.y onward) are world-readable (`0444` / `0644`) under default `sysfs` permissions, 
> meaning that an unprivileged local user or process can trigger the deadlock during routine device bind or unbind 
> activity, including at boot, where `waiting_for_supplier` remains exposed from `device_add()` until `driver_bound()` 
> removes it.  The write-side paths (`state_synced_store()` from 6.4 onward and `coredump_store()` across all affected 
> versions) require write access to the `sysfs` attribute (typically `root` / `CAP_SYS_ADMIN`), representing a local 
> Denial-of-Service (DoS) condition for an already-privileged user or management daemon racing device unbind or probe 
> failure.
> ```

````rust
Also important, the issue at hand is the driver core correctly honouring its own documented locking contract, thereby 
resulting in a classic ABBA deadlock condition.  `driver_probe_device()`'s documentation states that the function must 
be called with the device lock held, and `__device_driver_lock()` -- literally `device_lock(dev)` -- enforces said 
contract at every entry point, including `device_driver_attach()` and `__driver_attach()`.  As such, it is in honouring 
said contract, and because `kernfs_drain()` (`fs/kernfs/dir.c`) blocks a remover until every in-flight callback 
returns, that the two sides deadlock rather than merely contend.

As a note, `really_probe()` and `__device_release_driver()` frequently run on shared kernel workqueues for asynchronous 
probing and deferred-probe retries, so a thread wedged this way stalls every other operation on that device that 
requires `device_lock()` -- such as further `sysfs` accesses, suspend/resume, or additional probe or remove attempts -- 
and can also block unrelated devices queued behind it on the same workqueue, resulting in a broader stall that most 
likely requires a reboot to clear.

Examples
Sample Code
A review of the underlying code that causes the deadlock found that while it is an issue across all of the 
aforementioned versions, there are key differences between versions.  `state_synced` is `DEVICE_ATTR_RO`, with only 
`state_synced_show()` and without a write-side hazard on 6.1.196; from 6.4 onward -- so, from the tested versions, 
6.6.166, 6.12.123, 6.18.71, 7.3.11, and 7.4.0 -- it is `DEVICE_ATTR_RW` and `state_synced_store()` carries the 
identical lock-against-removal hazard on the write path as on the read path.  Moreover, 7.4.0 and 7.3.11 read and set 
the synced flag through the wrapper functions `dev_state_synced()` and `dev_test_and_set_state_synced()`, while 
6.18.71, 6.12.123, 6.6.166, and 6.1.196 directly touch `dev->state_synced`, although this is a minor detail and does 
nothing to increase, decrease, or otherwise affect the deadlock, since both still execute under `device_lock()`.  With 
these caveats in mind, we shall walk through the underlying responsible code with a single-version focus.

All three affected attributes share one shape: a `show()` or `store()` callback that takes `device_lock(dev)` for its 
own body and a removal path that reaches `device_remove_file()` or `driver_sysfs_remove()` while that identical lock is 
already held by the removing thread.  The snippets below, all from the Linux 7.4.0 source tree unless stated otherwise, 
show that shape for each attribute in turn, the real call chain proving the lock is genuinely held across the removal, 
the kernfs primitive that turns the contention into an unconditional block, and the two removal sites that were 
reviewed and tested but that do not risk deadlock.

`waiting_for_supplier_show()`, the reader side, takes `device_lock(dev)` around its entire body, to read the device's 
firmware-node (`fwnode`) supplier-link state, and then releases it before returning.  The same attribute is removed by 
`device_links_driver_bound()`, called from `driver_bound()`, which is, itself, called from `really_probe()`'s success 
path, with every valid path into that function taking `device_lock(dev)` first, via `__device_driver_lock()`, and 
holding it for the whole call.

`state_synced_show()` and, from 6.4.y onward, `state_synced_store()` take `device_lock(dev)` the same way, while 
`device_remove()` removes the attribute while that lock is held, reached from `really_probe()`'s failure paths and from 
`__device_release_driver()`.

`coredump` is `DEVICE_ATTR_WO` -- write-only, without a `show()` -- so the hazard here is the write-side mirror of the 
same shape: `coredump_store()` takes `device_lock(dev)` for its own body and `driver_sysfs_remove()` removes the 
attribute while that identical lock is already held by the removing thread, reached from the same `really_probe()` 
failure paths described above and from `__device_release_driver()`.  Kernfs's active-reference drain blocks on any 
in-flight file operation, not only a `read()`, so a thread parked inside `coredump_store()`'s `device_lock(dev)` call 
blocks the remover in the same manner that a blocked `show()` callback would.

The removal call is not a simple unlink -- `device_remove_file()` and `sysfs_remove_file()` reach `kernfs_remove()`, 
which calls `kernfs_drain()`, with that function containing a blocking wait for every in-flight callback on the node to 
finish.

As a side note, even with `CONFIG_LOCKDEP` enabled, `lockdep` only tracks `kn->dep_map` versus `dev->mutex` if both 
locking classes have been exercised in the same boot and `lockdep` does not prevent the deadlock -- it only prints a 
splat right as the deadlock occurs.

```c
static ssize_t waiting_for_supplier_show(struct device *dev,
                                         const struct device_attribute *attr,
                                         char *buf)
{
        bool val;

        device_lock(dev);
        scoped_guard(mutex, &fwnode_link_lock)
                val = !!fwnode_links_check_suppliers(dev->fwnode);
        device_unlock(dev);
        return sysfs_emit(buf, "%u\n", val);
} 
```
Code snippet from `drivers/base/core.c`'s `waiting_for_supplier_show()`, lines 1326-1337, showing the 
`device_lock(dev)` and `device_unlock(dev)` pair -- note that the nested `fwnode_link_lock` idiom differs 
(`scoped_guard(mutex, ...)` from 6.12.123 onward, with an explicit `mutex_lock()`/`mutex_unlock()` pair on 6.6.166 and 
6.1.196, so 6.6.y/6.1.y differ slightly from the above)

```c
static void driver_bound(struct device *dev)
{
        if (device_is_bound(dev)) {
                dev_warn(dev, "%s: device already bound\n", __func__);
                return;
        }

        dev_dbg(dev, "driver: '%s': %s: bound to device\n", dev->driver->name,
                __func__);

        klist_add_tail(&dev->p->knode_driver, &dev->driver->p->klist_devices);
        device_links_driver_bound(dev);

        device_pm_check_callbacks(dev);
```
Code from `drivers/base/dd.c`, lines 454-467, showing the call to `device_links_driver_bound()`

```c
/*
 * __device_driver_lock - acquire locks needed to manipulate dev->drv
 * @dev: Device we will update driver info for
 * @parent: Parent device. Needed if the device type requires parent lock
 *
 * This function will take the required locks for manipulating dev->drv.
 * Normally this will just be the @dev lock, but when called for a USB
 * interface, @parent lock will be held as well.
 */
static void __device_driver_lock(struct device *dev, struct device *parent)
{
        if (dev->type && dev->type->need_parent_lock && parent)
                device_lock(parent);
        device_lock(dev);
}
```
Snippet from `drivers/base/dd.c`, lines 1044-1058, showing the code that every valid caller of 
`really_probe()`/`driver_bound()` takes first

```c
/**
 * device_links_driver_bound - Update device links after probing its driver.
 * @dev: Device to update the links for.
 *
 * The probe has been successful, so update links from this device to any
 * consumers by changing their status to "available".
 *
 * Also change the status of @dev's links to suppliers to "active".
 *
 * Links without the DL_FLAG_MANAGED flag set are ignored.
 */
void device_links_driver_bound(struct device *dev)
{
        struct device_link *link, *ln;
        LIST_HEAD(sync_list);

        /*
         * If a device binds successfully, it's expected to have created all
         * the device links it needs to or make new device links as it needs
         * them. So, fw_devlink no longer needs to create device links to any
         * of the device's suppliers.
         *
         * Also, if a child firmware node of this bound device is not added as a
         * device by now, assume it is never going to be added. Make this bound
         * device the fallback supplier to the dangling consumers of the child
         * firmware node because this bound device is probably implementing the
         * child firmware node functionality and we don't want the dangling
         * consumers to defer probe indefinitely waiting for a device for the
         * child firmware node.
         */
        if (dev->fwnode && dev->fwnode->dev == dev) {
                fwnode_links_purge_suppliers(dev->fwnode);
                fw_devlink_pickup_dangling_consumers(dev);
        }
        device_remove_file(dev, &dev_attr_waiting_for_supplier);

        device_links_write_lock();
```
Snippet from `drivers/base/core.c`, lines 1375-1411, showing the attribute being removed via a call that, itself, 
blocks on the drain

```c
static ssize_t state_synced_show(struct device *dev,
                                 struct device_attribute *attr, char *buf)
{
        bool val;

        device_lock(dev);
        val = dev_state_synced(dev);
        device_unlock(dev);

        return sysfs_emit(buf, "%u\n", val);
}
static DEVICE_ATTR_RW(state_synced);
```
Code snippet from `drivers/base/dd.c`, lines 588-599, showing `state_synced_show()` and its unconditional 
`device_lock(dev)` acquisition

```c
static void device_remove(struct device *dev)
{
        device_remove_file(dev, &dev_attr_state_synced);
        device_remove_groups(dev, dev->driver->dev_groups);

        if (dev->bus && dev->bus->remove)
                dev->bus->remove(dev);
        else if (dev->driver->remove)
                dev->driver->remove(dev);
}
```
Code from `drivers/base/dd.c`, lines 619-628, with the corresponding removal

```c
static ssize_t coredump_store(struct device *dev, struct device_attribute *attr,
                            const char *buf, size_t count)
{
        device_lock(dev);
        dev->driver->coredump(dev);
        device_unlock(dev);

        return count;
}
static DEVICE_ATTR_WO(coredump);
```
Snippet from `drivers/base/dd.c`, lines 480-489, showing the lock-unlock in the core dump store function

```c
static void driver_sysfs_remove(struct device *dev)
{
        struct device_driver *drv = dev->driver;

        if (drv) {
                if (drv->coredump)
                        device_remove_file(dev, &dev_attr_coredump);
                sysfs_remove_link(&drv->p->kobj, kobject_name(&dev->kobj));
                sysfs_remove_link(&dev->kobj, "driver");
        }
}
```
Code from `drivers/base/dd.c`, lines 524-534, showing `driver_sysfs_remove()`, which is called from `really_probe()`'s 
failure paths and from `__device_release_driver()`, itself entered under `device_lock(dev)`

```c
/**
 * kernfs_drain - drain kernfs_node
 * @kn: kernfs_node to drain
 * @drop_supers: Set to true if this function is called with the
 *               kernfs_supers_rwsem locked.
 *
 * Drain existing usages and nuke all existing mmaps of @kn.  Multiple
 * removers may invoke this function concurrently on @kn and all will
 * return after draining is complete.
 */
static void kernfs_drain(struct kernfs_node *kn, bool drop_supers)
        __releases(&kernfs_root(kn)->kernfs_rwsem)
        __acquires(&kernfs_root(kn)->kernfs_rwsem)
{
        struct kernfs_root *root = kernfs_root(kn);

        lockdep_assert_held_write(&root->kernfs_rwsem);
        WARN_ON_ONCE(kernfs_active(kn));

        /*
         * Skip draining if already fully drained. This avoids draining and its
         * lockdep annotations for nodes which have never been activated
         * allowing embedding kernfs_remove() in create error paths without
         * worrying about draining.
         */
        if (atomic_read(&kn->active) == KN_DEACTIVATED_BIAS &&
            !kernfs_should_drain_open_files(kn))
                return;

        up_write(&root->kernfs_rwsem);
        if (drop_supers)
                up_read(&root->kernfs_supers_rwsem);

        if (kernfs_lockdep(kn)) {
                rwsem_acquire(&kn->dep_map, 0, 0, _RET_IP_);
                if (atomic_read(&kn->active) != KN_DEACTIVATED_BIAS)
                        lock_contended(&kn->dep_map, _RET_IP_);
        }

        wait_event(root->deactivate_waitq,
                   atomic_read(&kn->active) == KN_DEACTIVATED_BIAS);

        if (kernfs_lockdep(kn)) {
                lock_acquired(&kn->dep_map, _RET_IP_);
                rwsem_release(&kn->dep_map, _RET_IP_);
        }
```
Code snippet from `fs/kernfs/dir.c`'s `kernfs_drain()`, lines 500-545, with the blocking wait call to `wait_event()` 
that cannot return until every thread inside a `kernfs_get_active_of()`/`kernfs_put_active_of()`-guarded callback on 
the node has released that reference

Proven Unaffected Sites
`waiting_for_supplier` is also removed from two other call paths, neither of which have the same issue: an error-unwind 
inside `device_add()`'s attribute-creation helper and `device_remove_attrs()`, which is called from `device_del()`.  
The key is that `device_del()` locks, kills the device, unlocks, and, only later, calls `device_remove_attrs()`.  
Similar checks were made for the `uevent_*`, `online_*`, and `driver_override_*` methods in `core.c`/`dd.c`, which did 
not exhibit the same issue.

```c
/**
 * device_del - delete device from system.
 * @dev: device.
 *
 * This is the first part of the device unregistration
 * sequence. This removes the device from the lists we control
 * from here, has it removed from the other driver model
 * subsystems it was added to in device_add(), and removes it
 * from the kobject hierarchy.
 *
 * NOTE: this should be called manually _iff_ device_add() was
 * also called manually.
 */
void device_del(struct device *dev)
{
        struct subsys_private *sp;
        struct device *parent = dev->parent;
        struct kobject *glue_dir = NULL;
        struct class_interface *class_intf;
        unsigned int noio_flag;

        device_lock(dev);
        kill_device(dev);
        device_unlock(dev);

        if (dev->fwnode && dev->fwnode->dev == dev)
                dev->fwnode->dev = NULL;

        /* Notify clients of device removal.  This call must come
         * before dpm_sysfs_remove().
         */
        noio_flag = memalloc_noio_save();
        bus_notify(dev, BUS_NOTIFY_DEL_DEVICE);

        dpm_sysfs_remove(dev);
        if (parent)
                klist_del(&dev->p->knode_parent);
        if (MAJOR(dev->devt)) {
                devtmpfs_delete_node(dev);
                device_remove_sys_dev_entry(dev);
                device_remove_file(dev, &dev_attr_dev);
        }

        sp = class_to_subsys(dev->class);
        if (sp) {
                device_remove_class_symlinks(dev);

                mutex_lock(&sp->mutex);
                /* notify any interfaces that the device is now gone */
                list_for_each_entry(class_intf, &sp->interfaces, node)
                        if (class_intf->remove_dev)
                                class_intf->remove_dev(dev);
                /* remove the device from the class list */
                klist_del(&dev->p->knode_class);
                mutex_unlock(&sp->mutex);
                subsys_put(sp);
        }
        device_remove_file(dev, &dev_attr_uevent);
        device_remove_attrs(dev);
```
Code snippet from `drivers/base/core.c`'s `device_del()`, lines 3930-3988, showing that the lock is taken and released 
well before the attribute removal later in the code

Recommendation
The affected callbacks must stop indefinitely blocking on `device_lock(dev)`: the thread that already holds it cannot 
release it before the callback returns and the callback cannot return until the attribute's removal -- itself waiting 
for exactly that release -- lets `kernfs` finish draining its active reference, so that neither side can be made to 
yield as the code is currently structured.  The lock acquisition itself must become non-blocking or be completely 
restructured.

To the former, in `drivers/base/core.c`'s `waiting_for_supplier_show()` and in `drivers/base/dd.c`'s 
`coredump_store()`, `state_synced_show()`, and `state_synced_store()` -- none of which perform any state mutations 
prior to acquiring `device_lock(dev)` -- replace the blocking `device_lock(dev)` call with a new helper, 
`device_lock_sysfs()`, that attempts to acquire the lock with `device_trylock()` and, when it is contended, sleeps 5 
milliseconds (optionally with minor jitter to avoid thundering-herd contention) and calls `restart_syscall()`, thereby 
returning `-ERESTARTSYS`.  This aligns the locking paradigm with that of the neighbouring 
`lock_device_hotplug_sysfs()`, which already follows this pattern for an identical reader-versus-remover hazard, such 
that each callback either succeeds immediately or unwinds to release its `kernfs` active reference -- letting the 
removing thread's drain complete and cleanly returning `-ENODEV` if the syscall subsequently restarts after unlinking.  
Each callback must then propagate that negative error code when the lock cannot be taken.  Additionally, declare the 
new helper's prototype, `int device_lock_sysfs(struct device *dev);`, in `drivers/base/base.h` alongside the other 
driver-core-private declarations and define it in `drivers/base/core.c` next to `lock_device_hotplug_sysfs()`, so that 
it is visible to both `core.c` and `dd.c`.  The three removal sites themselves -- inside `device_links_driver_bound()`, 
`device_remove()`, and `driver_sysfs_remove()` -- keep holding `device_lock(dev)` exactly as before, since 
`really_probe()`, `driver_bound()`, and `__device_release_driver()` all require it by documented contract.  It is 
important to recognise that this paradigm would still allow for starvation, especially if jitter is not applied, and is 
non-ideal but is provided here solely for parity with existing design decisions and to proffer a "minimal changes" fix.

```c
int lock_device_hotplug_sysfs(void)
{
    if (mutex_trylock(&device_hotplug_lock))
        return 0;

    msleep(5);
    return restart_syscall();
}
```
Snippet from `drivers/base/core.c`, showing the current hotplug try-lock + sleep and return `restart_syscall()` 
paradigm -- a non-ideal paradigm (including because of the lack of jitter), but demonstrative of the more "minimal" fix 
discussed above
_______________________________________________
Sent through the Full Disclosure mailing list
https://nmap.org/mailman/listinfo/fulldisclosure
Web Archives & RSS: https://seclists.org/fulldisclosure/

````
