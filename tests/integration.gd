# This file only drives the real scene in tests. It is outside the exported game.
extends SceneTree

var failed := false
var receipts := 0
var machine
var panel

func expect(ok: bool, message: String):
    if not ok:
        push_error(message)
        failed = true

func _initialize():
    call_deferred("test")

func test():
    if not ClassDB.class_exists("LinSorter"):
        push_error("Native class missing. Build the DLL first.")
        quit(2)
        return
    var scene := (load("res://workshop.tscn") as PackedScene).instantiate()
    root.add_child(scene)
    machine = scene.get_node("Sorter")
    panel = scene.get_node("Hud")
    var original = machine.get_instance_id()
    machine.sorted.connect(func(): receipts += 1)
    expect(machine.speed == 1, "Inspector property should default to one")
    expect(machine.call("express_lane") == 0, "baseline routes red to A")
    for i in 24:
        await process_frame
    expect(machine.current_lane() == 0, "first red parcel is in flight to A")
    var jaw = scene.get_node("Plant/Yaw/Upper/Fore/Level/Head")
    var parcel = scene.get_node("Plant/Parcel0")
    expect((parcel.global_position + Vector3.UP * 0.8).distance_to(jaw.global_position) < 0.001, "gripper should hold parcel")
    panel.get_node("Pause").pressed.emit()
    var p = scene.get_node("Plant/Parcel0").global_position
    panel.get_node("Speed").pressed.emit()
    panel.get_node("Audio").pressed.emit()
    panel.get_node("Patch").pressed.emit()
    expect(machine.patch_id() == 1 and machine.express_lane() == 1, "patch must change the Lin function")
    expect(panel.get_node("Dispatch").text.ends_with("A 箱"), "HUD should keep the locked destination")
    expect(machine.current_lane() == 0, "gripped box must keep its original destination")
    expect(machine.get_instance_id() == original and machine.speed == 2, "patch lost instance state")
    expect(scene.get_node("Chime").volume_db < -60.0, "sound toggle")
    for i in 15:
        await process_frame
    expect(scene.get_node("Plant/Parcel0").global_position == p, "pause must freeze the arm")
    panel.get_node("Pause").pressed.emit()
    # A locked before patch, normal C, normal B, then a teal express box diverted to B.
    for k in 250:
        await process_frame
        if machine.sorted_count() == 1 and parcel.visible:
            var horizontal = Vector2(parcel.position.x, parcel.position.z)
            expect(horizontal.distance_to(Vector2(-1.38, 2.05)) < 0.001, "released parcel should stay over bin A")
        if machine.sorted_count() >= 4:
            break
    expect(machine.sorted_count() == 4 and receipts == 4, "one signal per box")
    expect(panel.get_node("Count0").text == "01" and panel.get_node("Count1").text == "02" and panel.get_node("Count2").text == "01", "incorrect routing after reload")
    panel.get_node("Patch").pressed.emit()
    expect(machine.patch_id() == 0 and machine.express_lane() == 0, "rollback")
    expect(machine.sorted_count() == 4 and machine.speed == 2, "rollback lost progress")
    for i in 10:
        expect(machine.toggle_patch() == 1 - i % 2, "repeat patch and rollback")
    for i in 180:
        await process_frame
        if machine.sorted_count() >= 7:
            break
    expect(receipts == 7 and panel.get_node("Total").text == "0007", "score updates")
    expect(panel.get_node("Count0").text == "03" and panel.get_node("Count1").text == "03" and panel.get_node("Count2").text == "01", "rollback routing")
    var others = []
    for i in 32:
        var n = ClassDB.instantiate("LinSorter")
        n.speed = 1 + i % 2
        expect(n.speed == 1 + i % 2, "independent property values")
        others.append(n)
    for n in others:
        expect(n.sorted_count() == 0, "instance state should not leak")
        n.free()
    print("Parcel integration | sorted=", receipts, " patch=", machine.patch_id(), " failed=", failed)
    # The dummy audio thread runs on wall time even at accelerated fixed FPS.
    scene.get_node("Chime").stop()
    scene.get_node("Grab").stop()
    scene.queue_free()
    for i in 8:
        OS.delay_msec(30)
        await process_frame
    quit(1 if failed else 0)
