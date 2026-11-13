extends GutTestLite
## Suite de pruebas unitarias para GameBootstrap verificando RN-01, RN-02 y casos borde.

var _fake_clock: FakeClock
var _bootstrap: GameBootstrap


func before_each() -> void:
	_fake_clock = FakeClock.new(1500)
	_bootstrap = GameBootstrap.new(_fake_clock)


func test_initialize_records_boot_timestamp_and_marks_initialized() -> void:
	assert_false(_bootstrap.is_initialized(), "Debe iniciar no inicializado")

	var ok := _bootstrap.initialize()

	assert_true(ok, "initialize() debe retornar true con un ClockPort válido")
	assert_true(_bootstrap.is_initialized(), "El estado debe cambiar a inicializado")
	assert_eq(_bootstrap.get_boot_timestamp_msec(), 1500, "Debe registrar el timestamp inicial del FakeClock")
	assert_eq(_fake_clock.calls_count, 1, "FakeClock debe haber sido consultado exactamente 1 vez")


func test_step_increments_tick_count_and_calculates_uptime() -> void:
	_bootstrap.initialize()
	_fake_clock.advance_msec(250)

	var tick_1 := _bootstrap.step()
	_fake_clock.advance_msec(100)
	var tick_2 := _bootstrap.step()

	assert_eq(tick_1, 1, "El primer step debe retornar tick 1")
	assert_eq(tick_2, 2, "El segundo step debe retornar tick 2")
	assert_eq(_bootstrap.get_tick_count(), 2, "El conteo total de ticks debe ser 2")
	assert_eq(_bootstrap.get_uptime_msec(), 350, "El uptime debe reflejar el avance de FakeClock (250 + 100)")


func test_step_fails_gracefully_before_initialize() -> void:
	var result := _bootstrap.step()

	assert_eq(result, -1, "step() sin inicializar debe devolver -1")
	assert_eq(_bootstrap.get_tick_count(), 0, "No debe incrementar ticks si no está inicializado")
	assert_eq(_bootstrap.get_uptime_msec(), 0, "El uptime sin inicializar debe ser 0")


func test_initialize_fails_when_clock_is_null() -> void:
	var invalid_bootstrap := GameBootstrap.new(null)

	var ok := invalid_bootstrap.initialize()

	assert_false(ok, "initialize() con reloj nulo debe retornar false")
	assert_false(invalid_bootstrap.is_initialized(), "No debe marcarse como inicializado si el reloj es nulo")
