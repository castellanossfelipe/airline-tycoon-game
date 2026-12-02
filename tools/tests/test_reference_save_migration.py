import reference_save_migration as ref


def test_the_swift_migration_tests_expect_what_the_reference_works_out(monkeypatch):
    monkeypatch.setattr("sys.argv", ["reference_save_migration.py", "--check"])
    ref.main()  # exits with the differences if the Swift tests' sets are not the reference's


def test_a_version_one_plane_is_a_stock_dakota_and_every_save_starts_in_new_york():
    save = {"fleet": {"plane-1": {"id": "plane-1"}}, "routes": {}}
    assert ref.specs_of(save) == [ref.STOCK]
    assert ref.reached_of(save) == {"KLGA"}
