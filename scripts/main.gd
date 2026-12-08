extends Node
# Asosiy sahna: 3D shahar va interfeysni (HUD) yaratadi.

const CityScript := preload("res://scripts/city/city.gd")
const HudScript := preload("res://scripts/ui/hud.gd")


func _ready() -> void:
    var city: Node3D = CityScript.new()
    city.name = "City"
    add_child(city)

    var hud = HudScript.new()
    hud.name = "HUD"
    hud.city = city
    add_child(hud)
