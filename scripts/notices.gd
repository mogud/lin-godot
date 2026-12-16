# Collect the notices from the actual engine used for the export.
extends SceneTree

func _initialize():
    var path := OS.get_cmdline_user_args()[0]
    var out := FileAccess.open(path, FileAccess.WRITE)
    if not out:
        push_error("Cannot write notices to " + path)
        quit(1)
        return
    out.store_line("Godot Engine " + Engine.get_version_info().string)
    out.store_line(Engine.get_license_text())
    out.store_line("\nThird-party components\n")
    for component in Engine.get_copyright_info():
        out.store_line(component.name)
        for part in component.parts:
            out.store_line("Files: " + ", ".join(part.files))
            for author in part.copyright:
                out.store_line("Copyright " + author)
            out.store_line("License: " + part.license + "\n")
    var licenses := Engine.get_license_info()
    for name in licenses:
        out.store_line("\n" + name + "\n")
        out.store_line(licenses[name])
    out.close()
    quit()
