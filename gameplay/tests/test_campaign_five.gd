extends CampaignCase
## On gece, en çok kişiyle.

func test_five_players_win_all_ten_days() -> void:
	await _win_all_days(5)
