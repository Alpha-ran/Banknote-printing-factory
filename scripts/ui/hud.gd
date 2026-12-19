extends CanvasLayer
signal command(action: String)
const INK := Color("242237")
const CREAM := Color("fff1d2")
const GOLD := Color("f6b62f")
const TEAL := Color("226d68")
const BLUSH := Color("ff9a73")
var ui := Control.new()
var stats: Label
var place: Label
var route := VBoxContainer.new()
var nav: PanelContainer
var head: PanelContainer
var scale_label: Label
var tip: Label
var report: PanelContainer
var card_title: Label
var card_body: Label
var card_buttons: HBoxContainer
var event_box: PanelContainer
var offer: Label
var notice: Label
var duration := 0.0
var view := ""
var shown_offer := ""
var buttons := {}
var mode_key := ""
var panel_on_left := false
var panel_pos_set := false
var badge: Label
var speed_buttons: Array[Button] = []
var split: Button
var light: Button
var status: Label
var order_button: Button
var objective: Label
var preview := false
var business: Array[Button] = []

func set_preview() -> void:
	preview = true
	for b in business:
		b.hide()
	for b in speed_buttons:
		b.hide()

func style(color: Color, stroke: Color, pad: int, radius := 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = stroke
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 7.0
	s.content_margin_bottom = 7.0
	s.shadow_size = 3
	s.shadow_offset = Vector2(0,2)
	s.shadow_color = Color(0.08,0.06,0.17,0.24)
	return s

func panel(at: Vector2, tint := CREAM) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = at
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_force_pass_scroll_events = false
	p.add_theme_stylebox_override("panel",style(tint,INK,12,13))
	ui.add_child(p)
	return p

func row(parent: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation",8)
	parent.add_child(r)
	return r

func column(parent: Node) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation",7)
	parent.add_child(c)
	return c

func caption(parent: Node, value: String, px := 16, color := INK) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",px)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func button(parent: Node, text: String, action: String, tint := TEAL) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_force_pass_scroll_events = false
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",CREAM if tint == TEAL or tint == INK else INK)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_stylebox_override("normal",style(tint,INK,10))
	b.add_theme_stylebox_override("hover",style(GOLD,INK,10))
	b.add_theme_stylebox_override("pressed",style(BLUSH,INK,10))
	b.pressed.connect(func(): command.emit(action))
	parent.add_child(b)
	return b

func build(font: Font) -> void:
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = Theme.new()
	ui.theme.default_font = font
	head = panel(Vector2(14,9))
	var line := row(head)
	place = caption(line,"",20,TEAL)
	stats = caption(line,"",17)
	business.append(button(line,"账本","ledger",INK))
	business.append(button(line,"存档","save"))
	business.append(button(line,"读档","load",INK))
	light = button(line,"日夜 · 自动","light",GOLD)
	split = button(line,"剖切","cut",GOLD)
	button(line,"−","wider",CREAM)
	scale_label = caption(line,"100%",15,INK)
	button(line,"＋","closer",CREAM)
	nav = panel(Vector2(14,84),INK)
	nav.add_child(route)
	route.add_theme_constant_override("separation",8)
	tip = caption(route,"巷尾十七号",16,CREAM)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buttons.enter = button(route,"进酒吧 →","enter",GOLD)
	buttons.exit = button(route,"← 回街道","exit",CREAM)
	buttons.down = button(route,"下楼去工厂 ↓","down",GOLD)
	buttons.up = button(route,"↑ 回酒吧","up",GOLD)
	buttons.worker = button(route,"阿猜","worker",CREAM)
	buttons.m0 = button(route,"青轮 01","m0",CREAM)
	buttons.m1 = button(route,"红匣 02","m1",CREAM)
	order_button = button(route,"今日加单","orders",GOLD)
	business.append(order_button)
	var deck := panel(Vector2.ZERO)
	var bottom := row(deck)
	var info := column(bottom)
	objective = caption(info,"",15,INK)
	status = caption(info,"",17,TEAL)
	var help := caption(route,"滚轮  缩放\n双击  跟随\nF  聚焦    Esc  返回",13,CREAM)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for rate in [1,2,4]:
		speed_buttons.append(button(bottom,str(rate)+"×","rate"+str(rate),INK))
	button(bottom,"全景","reset",GOLD)
	event_box = panel(Vector2.ZERO,BLUSH)
	var event_col := column(event_box)
	offer = caption(event_col,"",17)
	var offer_row := row(event_col)
	button(offer_row,"请客  ฿35","tea",INK)
	button(offer_row,"婉拒","skip",CREAM)
	event_box.visible = false
	notice = caption(ui,"",17,CREAM)
	notice.add_theme_stylebox_override("normal",style(INK,INK,15))
	notice.visible = false
	report = panel(Vector2(18,165))
	var content := column(report)
	var header := row(content)
	card_title = caption(header,"",22,TEAL)
	card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(header,"×","close",CREAM)
	badge = caption(content,"",16,INK)
	badge.add_theme_stylebox_override("normal",style(GOLD,INK,9))
	card_body = caption(content,"",16)
	card_body.custom_minimum_size.x = 312.0
	card_body.add_theme_constant_override("line_spacing",6)
	card_buttons = row(content)
	report.visible = false
	deck.name = "Controls"

func toast(t: String) -> void:
	notice.text = t
	notice.visible = true
	duration = 3.4
	notice.reset_size()

func show_view(key: String) -> void:
	view = key
	panel_pos_set = false
	mode_key = ""
	report.visible = not key.is_empty()

func set_actions(key: String, items: Array) -> void:
	if key == mode_key:
		return
	mode_key = key
	for child in card_buttons.get_children():
		card_buttons.remove_child(child)
		child.queue_free()
	for item in items:
		button(card_buttons,item[0],item[1],item[2])
	report.reset_size()

func refresh(sim, cam, level: int, lighting: int, cut: bool, dt: float, target_x: float) -> void:
	var s: Dictionary = sim.s
	var screen := ui.size
	var deck: PanelContainer = ui.get_node("Controls")
	head.position.x = floorf((screen.x-head.size.x)*0.5)
	deck.position = Vector2(floorf((screen.x-deck.size.x)*0.5),screen.y-deck.size.y-8.0)
	place.text = ["曼谷街头","酒吧  1F","工厂  B1"][level]
	stats.text = "   ฿%d   ·   %s   ·   %d×  " % [s.cash,sim.time_text(),s.speed]
	light.text = ["日夜 · 自动","预设 · 白天","预设 · 霓虹"][lighting+1]
	split.visible = level != 0
	split.text = "剖切视图" if cut else "内部视图"
	scale_label.text = ["100%","120%","150%","200%"][cam.step_index]
	for key in buttons:
		buttons[key].visible = key in [["enter"],["exit","down"],["worker","m0","m1","up"]][level]
	for i in 3:
		var rate: int = [1,2,4][i]
		speed_buttons[i].text = ("● " if rate == s.speed else "")+str(rate)+"×"
	status.text = ["点击粉色招牌下的入口，或按左侧的进酒吧按钮。","穿过吧台，点击右侧楼梯前往地下工厂。","选一台机器，安排阿猜值守。"][level]
	if level == 2 or not s.tour:
		status.text = "%s    /    青轮 %s %d%%    ·    红匣 %s %d%%    ·    已交付 %d 批" % [sim.task_text(),sim.status(0),percent(sim,0),sim.status(1),percent(sim,1),s.paid[0]+s.paid[1]]
	objective.visible = not preview
	if not preview:
		order_button.text = sim.order_text().replace(" · ","\n")
		route.get_parent().reset_size()
		var total: int = s.paid[0]+s.paid[1]
		if not s.order.is_empty() and s.order.status=="active":
			var contract: Dictionary = sim.cfg.offers[s.order.kind]
			objective.text = "%s   青轮 %d/%d   红匣 %d/%d   ·   按时交付另得 ฿%d" % [contract.name,sim.order_count(0),contract.goal[0],sim.order_count(1),contract.goal[1],contract.bonus]
		elif total==0 and s.tour:
			objective.text = "首班目标   到地下工厂选一台设备派工，或先接加单。"
		elif total==0:
			objective.text = "首班目标   交付第一批。阿猜到岗后才开始计时。"
		elif s.order.is_empty():
			objective.text = "首单已收款   ·   今日加单可选   ·   账本可查每笔收支"
		else:
			objective.text = "本日加单   "+sim.order_text()+"   ·   次日刷新"
	if preview:
		stats.text = "  仅探索  ·  固定酒吧开局  "
		if level == 2:
			status.text = "巡视中   /   双击跟随阿猜，点选两台设备查看档案。"
	if is_instance_valid(cam.follow):
		status.text = "跟随中  ·  "+status.text
	duration -= dt
	notice.visible = duration > 0
	notice.position = Vector2(16,deck.position.y-49)
	event_box.visible = not s.pending.is_empty()
	if event_box.visible:
		shown_offer = s.pending.id
		offer.text = "！奶茶加冰    还剩 %d 分钟\n疲劳减 18%%  ·  到期自动婉拒" % ceili((s.pending.due-s.tick)/20.0)
		event_box.position = Vector2(screen.x-event_box.size.x-18,82)
	else:
		shown_offer = ""
	if view.is_empty():
		return
	fill_card(sim)
	report.reset_size()
	if not panel_pos_set or absf(target_x - screen.x*0.5) > screen.x*0.12:
		panel_on_left = target_x > screen.x*0.5
		panel_pos_set = true
	var x := nav.position.x+nav.size.x+8.0 if panel_on_left else screen.x-report.size.x-15.0
	report.position = Vector2(x,210.0 if event_box.visible and not panel_on_left else 144.0)

func percent(sim, id: int) -> int:
	return int(100.0*sim.s.progress[id]/sim.cfg.machines[id].ticks)

func fill_card(sim) -> void:
	var s: Dictionary = sim.s
	if preview and view in ["worker","m0","m1"]:
		if view == "worker":
			card_title.text = sim.cfg.worker_name+"    /    工人 01"
			badge.text = "「两只手，可我只有一个人。」"
			card_body.text = "熟练工  ·  嘴硬，爱喝冰茶\n巡视路线    青轮、休息区、红匣"
			set_actions(view,[["跟随","follow",GOLD],["聚焦","focus",INK]])
		else:
			var index := 0 if view == "m0" else 1
			card_title.text = sim.cfg.machines[index].name
			badge.text = "独立工位  ·  需要一人值守"
			card_body.text = "机身编号   "+sim.cfg.machines[index].id+"\n巡视预览期间不结算订单。"
			set_actions(view,[["聚焦","focus",INK]])
		return
	match view:
		"worker":
			card_title.text = sim.cfg.worker_name+"    /    工人 01"
			badge.text = "「两只手，可我只有一个人。」"
			card_body.text = "熟练工  ·  嘴硬，爱喝冰茶\n当前    %s\n疲劳    %d%%     ·     日薪 ฿%d\n关系    酒吧的第一名搭档" % [sim.task_text(),int(s.fatigue/10),sim.cfg.wage]
			set_actions(view,[["跟随","follow",GOLD],["休息","rest",TEAL],["聚焦","focus",INK]])
		"m0","m1":
			var i := 0 if view == "m0" else 1
			var m: Dictionary = sim.cfg.machines[i]
			card_title.text = m.name+"   /   Lv.1"
			badge.text = sim.status(i)+"   ·   需要一人值守"
			card_body.text = "虚构订单    %d%%   ·   已交付 %d 批\n每批  ฿%d     ·     工时 %d 分钟\n每日维护  ฿%d\n改派时保留未完成的进度。" % [percent(sim,i),s.paid[i],m.revenue,int(m.ticks/20),m.maintenance]
			if s.fault[i]:
				set_actions(view+"fix",[["检修  ฿65","fix"+str(i),BLUSH],["聚焦","focus",INK]])
			else:
				set_actions(view,[["派阿猜值守","job"+str(i),GOLD],["休息","rest",TEAL],["聚焦","focus",INK]])
		"orders":
			card_title.text = "巷尾订单板"
			badge.text = "每天限选一份   ·   到期只失去奖金"
			if s.order.is_empty():
				var items := []
				var details := PackedStringArray()
				var key := "offers"
				for i in 2:
					var o: Dictionary = sim.cfg.offers[i]
					details.append("%s   %d 分钟   +฿%d" % [o.name,o.minutes,o.bonus])
					details.append("青轮 %d 批  ·  红匣 %d 批" % [o.goal[0],o.goal[1]])
					if sim.can_take(i):
						items.append([o.name,"accept"+str(i),GOLD if i==0 else TEAL])
						key += str(i)
					else:
						details.append("距午夜不足，明天再来")
				details.append("接单即计时，仅统计接单后交付的批次。")
				card_body.text = "\n".join(details)
				set_actions(key,items)
			else:
				var o: Dictionary = sim.cfg.offers[s.order.kind]
				badge.text = sim.order_text()
				card_body.text = "%s   ·   奖金 ฿%d\n青轮 %d/%d 批    红匣 %d/%d 批\n普通订单按原价另结。\n到午夜可再次接单。" % [o.name,o.bonus,sim.order_count(0),o.goal[0],sim.order_count(1),o.goal[1]]
				if buttons.worker.visible:
					set_actions("dispatch",[["值守青轮","job0",TEAL],["值守红匣","job1",GOLD],["休息","rest",INK]])
				else:
					set_actions("away",[["关闭","close",INK]])
		"ledger":
			card_title.text = "收支小票"
			badge.text = "今日  +%d  /  −%d    ·    余额  ฿%d" % [s.income,s.expense,s.cash]
			var lines := PackedStringArray()
			if not s.days.is_empty():
				var last: Dictionary = s.days.back()
				lines.append("昨日净额    ฿%d" % (last.income-last.expense))
			for i in mini(6,s.ledger.size()):
				var entry: Dictionary = s.ledger[-i-1]
				lines.append("%02d:%02d   %s   %+d" % [int(entry.tick/1200)%24,int(entry.tick/20)%60,entry.reason,entry.amount])
			if s.ledger.is_empty():
				lines.append("首笔订单交付后会自动入账。")
			if not s.history.is_empty():
				lines.append("上次奶茶单    "+s.history.back().result)
			card_body.text = "\n".join(lines)
			set_actions(view,[["从备份恢复","confirm_backup",INK]])
		"load","backup":
			card_title.text = "读取上一份备份" if view=="backup" else "读取存档"
			badge.text = "读档前世界继续运行"
			card_body.text = "成功读取将替换当前未保存进度。\n读取失败会保留本局。"
			set_actions(view,[["确认读取","read_"+view,GOLD],["返回","close",INK]])
