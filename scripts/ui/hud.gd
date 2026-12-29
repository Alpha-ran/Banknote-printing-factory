extends CanvasLayer
signal command(action: String)
const INK := Color("1d102b")
const CREAM := Color("fff6f3")
const GOLD := Color("ffb372")
const TEAL := Color("60f1db")
const BLUSH := Color("ff709e")
var ui := Control.new()
var stats: Label
var place: Label
var route := VBoxContainer.new()
var nav: PanelContainer
var head: PanelContainer
var scale_label: Label
var tip: Label
var onsite: HBoxContainer
var onsite_action: Button
var onsite_close: Button
var station := -1
var report: PanelContainer
var card_title: Label
var card_body: Label
var card_buttons: HBoxContainer
var scene_button:Button
var event_box: PanelContainer
var choice_a: Button
var choice_b: Button
var event_title: Label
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
var drawer := false
var menu: Button
var clock_panel: PanelContainer
var actions: PanelContainer
var brand: Label
var wallet: Label
var shortcuts: HBoxContainer
var tab:Button
var sheet:PanelContainer
var page_title:Label
var page_body:Label
var heading:Label
var options:VBoxContainer
var page_key:=""
var enter_story:Button
var resume_story:Button
var second_story:Button
var third_story:Button
var restart:Button
var confirm_restart:ConfirmationDialog
var confirm_second:ConfirmationDialog
var business: Array[Button] = []

func set_preview() -> void:
	preview = true
	for b in business:
		b.hide()
	for b in speed_buttons:
		b.hide()

func style(color: Color, stroke: Color, pad: int, radius := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = stroke
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 7.0
	s.content_margin_bottom = 7.0
	s.shadow_size = 5
	s.shadow_offset = Vector2(0,3)
	s.shadow_color = Color(0.08,0.06,0.17,0.24)
	return s

func panel(at: Vector2, tint := CREAM) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = at
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_force_pass_scroll_events = false
	p.add_theme_stylebox_override("panel",style(Color("101c20f5"),Color("53615c") if tint!=BLUSH else GOLD,13,5))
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

func caption(parent: Node, value: String, px := 16, color := CREAM) -> Label:
	var label := Label.new()
	label.text = value
	if px>=17:
		label.add_theme_font_override("font",display_face if px>=20 else strong)
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",maxi(11,roundi(px*0.85)))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func button(parent: Node, text: String, action: String, tint := TEAL) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font",strong)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_force_pass_scroll_events = false
	b.add_theme_font_size_override("font_size",13)
	b.custom_minimum_size = Vector2(36,32)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var solid := tint==GOLD or tint==BLUSH or action=="orders"
	var fill:=Color("ff729f") if action=="orders" else tint
	b.add_theme_color_override("font_color",INK if solid else (TEAL if tint==TEAL else CREAM))
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_stylebox_override("normal",style(fill if solid else Color("ffffff10"),Color.TRANSPARENT,12,19))
	b.add_theme_stylebox_override("hover",style(Color("fff0da"),Color.WHITE,12,19))
	b.add_theme_stylebox_override("pressed",style(TEAL,TEAL,12,19))
	b.pressed.connect(func(): dispatch(action))
	parent.add_child(b)
	return b

func dispatch(action: String) -> void:
	if action=="n_second" and (FileAccess.file_exists("user://sailom.sav") or FileAccess.file_exists("user://sailom.sav.bak")):
		confirm_second.popup_centered()
		return
	if action=="restart_confirm":
		confirm_restart.popup_centered()
		return
	if action=="menu":
		toggle_menu()
		return
	if action not in ["wider","closer","cut","light","reset","rate1","rate2","rate4"]:
		drawer=false
		nav.hide()
	if action=="onsite":
		if (station>=0 or view=="meal") and onsite.visible:
			command.emit(str(onsite_action.get_meta("command","close")))
		return
	command.emit(action)

func toggle_menu() -> void:
	if not view.is_empty():
		command.emit("close")
	drawer=not drawer
	nav.visible=drawer
	if drawer:
		if slide!=null and slide.is_valid():
			slide.kill()
		nav.modulate.a=0.35
		slide=nav.create_tween()
		slide.tween_property(nav,"modulate:a",1.0,0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	menu.text="收起" if drawer else "管理"

func divider(parent: Node) -> void:
	var d := ColorRect.new()
	d.color=Color("55355e")
	d.custom_minimum_size=Vector2(1,1)
	d.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(d)

func build(font: Font) -> void:
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = Theme.new()
	ui.theme.default_font = font
	strong.base_font=font
	strong.variation_embolden=0.58
	display_face.base_font=font
	display_face.variation_embolden=1.03
	display_face.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-0.18,1),Vector2.ZERO)
	head = panel(Vector2(20,16))
	var line := row(head)
	line.add_theme_constant_override("separation",14)
	skin(head,"identity")
	brand=caption(line,"17",30,INK)
	brand.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	brand.custom_minimum_size.x=47
	var city:=column(line)
	city.add_theme_constant_override("separation",-4)
	caption(city,"SOI   /   BANGKOK",11,Color("ff90ba"))
	place=caption(city,"",16)
	place.add_theme_font_override("font",strong)
	divider(line)
	menu=button(line,"管理","menu",TEAL)
	menu.tooltip_text="管理菜单   Tab"
	clock_panel=panel(Vector2.ZERO)
	skin(clock_panel,"time")
	var clock_row:=row(clock_panel)
	clock_row.add_theme_constant_override("separation",12)
	wallet=caption(clock_row,"",20,TEAL)
	divider(clock_row)
	stats=caption(clock_row,"",16)
	var speeds:=row(clock_row)
	speeds.add_theme_constant_override("separation",2)
	for rate in [1,2,4]:
		speed_buttons.append(button(speeds,str(rate)+"×","rate"+str(rate),INK))
	nav=panel(Vector2(20,96),INK)
	skin(nav,"cover")
	nav.add_child(route)
	route.add_theme_constant_override("separation",11)
	tip=caption(route,"十七號印務",25,CREAM)
	tip.add_theme_constant_override("outline_size",5)
	tip.add_theme_color_override("font_outline_color",Color("481639"))
	tip.custom_minimum_size=Vector2(275,92)
	tip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption(route,"运营中心      /      OPERATIONS",13,Color("ffa6c6"))
	shortcuts=row(route)
	buttons.worker=button(shortcuts,"阿猜","worker")
	var records:=row(route)
	business.append(button(records,"黑市与人情","market",GOLD))
	business.append(button(records,"账本","ledger"))
	business.append(button(records,"存档","save",INK))
	business.append(button(records,"读档","load",INK))
	buttons.exit=button(route,"←","exit",INK)
	divider(route)
	caption(route,"镜头与灯光      /      CAMERA",13,TEAL)
	var modes:=row(route)
	light=button(modes,"日夜 · 自动","light",INK)
	split=button(modes,"剖切","cut",INK)
	var zoom:=row(route)
	button(zoom,"−","wider",INK)
	scale_label=caption(zoom,"100%",15)
	scale_label.custom_minimum_size.x=50
	scale_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(zoom,"＋","closer",INK)
	button(zoom,"全景","reset",INK)
	caption(route,"WASD 移动    E 互动    滚轮缩放    Esc 返回",13,Color("cab2d9"))
	nav.hide()
	var deck:=panel(Vector2.ZERO)
	skin(deck,"mission")
	var bottom:=row(deck)
	var accent:=ColorRect.new()
	accent.custom_minimum_size.x=13
	accent.color=Color.TRANSPARENT
	bottom.add_child(accent)
	var info:=column(bottom)
	info.add_theme_constant_override("separation",3)
	objective=caption(info,"",16,GOLD)
	objective.add_theme_font_override("font",strong)
	status=caption(info,"",14,Color("e4d8fa"))
	actions=panel(Vector2.ZERO)
	skin(actions,"quick")
	var quick:=row(actions)
	enter_story=button(quick,"七夜主线","n_start",BLUSH)
	third_story=button(quick,"第三章试玩","n_preview3",GOLD)
	second_story=button(quick,"继续第二章","n_continue2",BLUSH)
	resume_story=button(quick,"继续七夜","n_resume",BLUSH)
	restart=button(route,"重新开始七夜","restart_confirm",INK)
	confirm_restart=ConfirmationDialog.new()
	confirm_restart.title="重新开局"
	confirm_restart.dialog_text="重新开始会覆盖七夜进度。自由经营存档保留。"
	confirm_restart.ok_button_text="确认重开"
	confirm_restart.cancel_button_text="取消"
	confirm_restart.confirmed.connect(func(): dispatch("n_start"))
	add_child(confirm_restart)
	confirm_second=ConfirmationDialog.new()
	confirm_second.title="已有第二章进度"
	confirm_second.dialog_text="从本次结局开始会覆盖第二章存档。\n要保留进度，请取消并回街道，选择「继续第二章」。"
	confirm_second.ok_button_text="重新开始第二章"
	confirm_second.cancel_button_text="取消"
	confirm_second.confirmed.connect(func(): command.emit("n_second"))
	add_child(confirm_second)
	tab=button(ui,"","n_book",BLUSH)
	sheet=panel(Vector2(20,94))
	sheet.add_theme_stylebox_override("panel",style(Color("20142df5"),Color("734160"),18,14))
	var page:=column(sheet)
	heading=caption(page,"",14,TEAL)
	page_title=caption(page,"",23,CREAM)
	page_body=caption(page,"",16,Color("f8dfdc"))
	page_body.add_theme_constant_override("line_spacing",6)
	options=column(page)
	sheet.hide()
	tab.hide()
	order_button=button(quick,"今日加单","orders",TEAL)
	business.append(order_button)
	buttons.enter=button(quick,"↑","enter",GOLD)
	buttons.down=button(quick,"↓","down",GOLD)
	buttons.up=button(quick,"↑","up",INK)
	buttons.alley=button(route,"↓","alley",INK)
	buttons.return_room=button(quick,"↑","return_room",INK)
	buttons.van=button(quick,"→","van",GOLD)
	var doors:Dictionary={"east":"→","west":"←","cinema":"→","lounge":"←","dock":"↓","screen":"↑","outside":"↓"}
	for door in doors:
		buttons[door]=button(quick,doors[door],door,GOLD)
	for portal_id in doors.keys()+["enter","exit","up","down","alley","return_room","van"]:
		buttons[portal_id].add_theme_font_size_override("font_size",19)
		buttons[portal_id].custom_minimum_size=Vector2(46,35)
	event_box = panel(Vector2.ZERO,BLUSH)
	skin(event_box,"card")
	var event_col := column(event_box)
	event_title=caption(event_col,"",18,GOLD)
	offer = caption(event_col,"",15)
	offer.add_theme_constant_override("line_spacing",4)
	scene_button=button(event_col,"查看现场","scene_event",TEAL)
	var offer_row := row(event_col)
	choice_a=button(offer_row,"请客  ฿15","tea",GOLD)
	choice_b=button(offer_row,"婉拒","skip",CREAM)
	event_box.visible = false
	notice = caption(ui,"",17,CREAM)
	notice.add_theme_stylebox_override("normal",style(INK,Color("ff6baf"),15))
	notice.visible = false
	onsite=row(ui)
	onsite.mouse_filter=Control.MOUSE_FILTER_STOP
	onsite.mouse_force_pass_scroll_events=false
	onsite_action=button(onsite,"派阿猜值守","onsite",GOLD)
	onsite_close=button(onsite,"×","close",INK)
	onsite_close.add_theme_stylebox_override("normal",style(INK,Color("81506d"),10,18))
	onsite.hide()
	report = panel(Vector2(18,165))
	skin(report,"card")
	var content := column(report)
	var header := row(content)
	card_title = caption(header,"",22,TEAL)
	card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(header,"×","close",CREAM)
	badge = caption(content,"",16,INK)
	badge.add_theme_stylebox_override("normal",style(Color("fbb3c9"),INK,9))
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
	drawer=false
	nav.hide()
	view = key
	panel_pos_set = false
	mode_key = ""
	station=["m0","m1"].find(key)
	onsite.hide()
	report.visible = station<0 and key!="meal" and not key.is_empty()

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

func refresh(sim, cam, level: int, lighting: int, cut: bool, dt: float, target: Vector2) -> void:
	var s: Dictionary = sim.s
	var screen := ui.size
	var target_x:=target.x
	var deck: PanelContainer = ui.get_node("Controls")
	menu.text="收起" if drawer else "管理"
	shortcuts.visible=level==2
	nav.reset_size()
	for box in [head,clock_panel,deck,actions]:
		box.reset_size()
	clock_panel.position=Vector2(screen.x-clock_panel.size.x-20,16)
	deck.position=Vector2(minf(screen.x*.30,screen.x-actions.size.x-deck.size.x-55) if level==2 and screen.x>=1100 else 20,screen.y-deck.size.y-16)
	actions.position=Vector2(screen.x-actions.size.x-20,screen.y-actions.size.y-16)
	place.text = ["曼谷街头","酒吧   /   1F","工厂   /   B1","装卸后巷","酒吧   /   东厅","酒吧   /   放映间"][level]
	wallet.text="฿  %s"%s.cash
	wallet.visible=not preview
	stats.text=sim.time_text()
	light.text = ["日夜 · 自动","预设 · 白天","预设 · 霓虹"][lighting+1]
	split.visible = level in [1,2]
	split.text = "剖切视图" if cut else "内部视图"
	scale_label.text = ["100%","120%","150%","200%"][cam.step_index]
	for key in buttons:
		buttons[key].visible = key in [["enter"],["exit","down","east"],["worker","m0","m1","up","alley"],["return_room","van","screen"],["west","cinema"],["lounge","dock"]][level]
		if s.chapter.has("act2") and s.chapter.ending=="shut":
			buttons[key].visible=key==("outside" if level==0 else "van")
	for i in 3:
		var rate: int = [1,2,4][i]
		var active: bool=rate==s.speed
		var speed:=speed_buttons[i]
		if not speed.has_meta("active") or speed.get_meta("active")!=active:
			speed.set_meta("active",active)
			speed.add_theme_color_override("font_color",INK if active else Color("f2d5fa"))
			speed.add_theme_stylebox_override("normal",style(Color("ff83ad") if active else Color.TRANSPARENT,Color.TRANSPARENT,9,20))
	status.text = ["曼谷   /   2010","巷尾十七号   /   2010","选一台机器，安排阿猜值守。","曼谷   /   2010","东厅   /   长桌与茶座","放映间   /   现场配音"][level]
	if level == 2 or not s.tour:
		status.text = "%s    /    青轮 %s %d%%    ·    红匣 %s %d%%    ·    已交付 %d 批" % [sim.task_text(),sim.status(0),percent(sim,0),sim.status(1),percent(sim,1),s.paid[0]+s.paid[1]]
	if level==3:
		status.text="曼谷   /   2010"
	order_button.visible=not preview and level!=3
	objective.visible = not preview and level!=3
	if not preview:
		order_button.text = sim.order_text()
		route.get_parent().reset_size()
		var total: int = s.paid[0]+s.paid[1]
		if not s.order.is_empty() and s.order.status=="active":
			var contract: Dictionary = sim.cfg.offers[s.order.kind]
			objective.text = "%s   青轮 %d/%d   红匣 %d/%d   ·   按时交付另得 ฿%d" % [contract.name,sim.order_count(0),contract.goal[0],sim.order_count(1),contract.goal[1],contract.bonus]
		elif total==0 and s.tour:
			objective.text = "首班目标   点选机器派工，或先接加单。"
		elif total==0:
			objective.text = "首班目标   交付第一批。阿猜到岗后才开始计时。"
		elif s.order.is_empty():
			objective.text = "首单已收款   ·   今日加单可选   ·   账本可查每笔收支"
		else:
			objective.text = "本日加单   "+sim.order_text()+"   ·   次日刷新"
	if preview:
		stats.text = "  仅探索  ·  固定酒吧开局  "
		if level == 2:
			status.text = "巡视中   /   双击跟随阿猜，点机器即可聚焦。"
	if is_instance_valid(cam.follow):
		status.text = "跟随中  ·  "+status.text
	duration -= dt
	notice.visible = duration > 0
	notice.position = Vector2(deck.position.x,deck.position.y-49)
	if not preview:
		var deal:Dictionary=s.story.deal
		if not deal.is_empty() and deal.status=="active":
			objective.text="黑市  ·  %s    %d/%d 批    剩 %d 分钟    +฿%d" % [sim.PARTNERS[deal.who],s.paid[deal.who]-deal.base,2+deal.who,ceili((deal.due-s.tick)/20.0),deal.bonus]
		if s.tick<s.story.pause_until:
			status.text="停工中    剩 %d 分钟  ·  合同照常计时"%ceili((s.story.pause_until-s.tick)/20.0)
		stats.text+="   暴露 %d"%s.story.rep[0]
	event_box.visible = not s.pending.is_empty()
	if event_box.visible:
		shown_offer = s.pending.id
		scene_button.visible=level!=(2 if s.pending.kind=="tea" else 1)
		scene_button.text="↓" if level==1 else "↑"
		var entry:Array=sim.STORIES[s.pending.kind]
		event_title.text="%s    /    剩 %d 分钟"%[entry[0],ceili((s.pending.due-s.tick)/20.0)]
		choice_a.text=entry[2][0]
		choice_b.text=entry[3][0]
		offer.text="%s\n\n①  %s\n②  %s   ·   超时默认"%[entry[1],sim.effects(entry[2]),sim.effects(entry[3])]
		event_box.reset_size()
		event_box.position = Vector2(screen.x-event_box.size.x-18,82)
	else:
		shown_offer = ""
	if view=="meal":
		var resting: bool=not s.tour and s.task==-1
		onsite_action.text="聚焦" if preview else (("休息中" if s.state=="rest" else "前往中") if resting else "叫阿猜用餐")
		onsite_action.tooltip_text="疲劳 %d%%   ·   到达休息区后恢复体力，保留设备进度。"%int(s.fatigue/10)
		onsite_action.set_meta("command","focus" if preview else ("close" if resting else "meal_break"))
		onsite.visible=Rect2(Vector2.ZERO,screen).has_point(target)
		onsite.reset_size()
		onsite.position=Vector2(clampf(target.x-onsite.size.x*.5,6,screen.x-onsite.size.x-6),clampf(target.y+9,82,deck.position.y-onsite.size.y-8)).round()
		return
	if station>=0:
		var m: Dictionary=sim.cfg.machines[station]
		var cmd: String="job"+str(station)
		var label: String="派阿猜值守"
		if preview:
			cmd="focus"
			label="聚焦"
		elif s.fault[station]:
			cmd="fix"+str(station)
			label="检修  ฿350"
		elif not s.tour and s.task==station:
			cmd="rest"
			label="休息"
		onsite_action.text=label
		onsite_action.tooltip_text="%s   %d%%   ·   每批 ฿%d   ·   %d 分钟   ·   维护 ฿%d/日"%[m.name,percent(sim,station),m.revenue,int(m.ticks/20),m.maintenance]
		onsite_action.set_meta("command",cmd)
		onsite.visible=Rect2(Vector2.ZERO,screen).has_point(target)
		onsite.reset_size()
		onsite.position=Vector2(clampf(target.x-onsite.size.x*0.5,6,screen.x-onsite.size.x-6),clampf(target.y+6,82,deck.position.y-onsite.size.y-8)).round()
		return
	if view.is_empty():
		return
	fill_card(sim)
	report.reset_size()
	if not panel_pos_set or absf(target_x - screen.x*0.5) > screen.x*0.12:
		panel_on_left = event_box.visible or view=="market" or target_x > screen.x*0.5
		panel_pos_set = true
	var x := 20.0 if panel_on_left else screen.x-report.size.x-20.0
	report.position = Vector2(x,minf(228.0,screen.y-report.size.y-95) if event_box.visible and not panel_on_left else 86.0)

func percent(sim, id: int) -> int:
	return int(100.0*sim.s.progress[id]/sim.cfg.machines[id].ticks)

func fill_card(sim) -> void:
	var s: Dictionary = sim.s
	if preview and view=="worker":
		if view == "worker":
			card_title.text = sim.cfg.worker_name+"    /    工人 01"
			badge.text = "「两只手，可我只有一个人。」"
			card_body.text = "熟练工  ·  嘴硬，爱喝冰茶\n巡视路线    青轮、休息区、红匣"
			set_actions(view,[["跟随","follow",GOLD],["聚焦","focus",INK]])
		return
	match view:
		"worker":
			card_title.text = sim.cfg.worker_name+"    /    工人 01"
			badge.text = "「两只手，可我只有一个人。」"
			card_body.text = "熟练工  ·  嘴硬，爱喝冰茶\n当前    %s\n疲劳    %d%%     ·     日薪 ฿%d\n信任    %d / 100" % [sim.task_text(),int(s.fatigue/10),sim.cfg.wage,s.story.rep[1]]
			set_actions(view,[["跟随","follow",GOLD],["休息","rest",TEAL],["聚焦","focus",INK]])
		"market":
			card_title.text="十七巷    /    黑市与人情"
			var r:Array=s.story.rep
			badge.text="暴露 %d    ·    阿猜 %d    酒吧 %d    街坊 %d"%[r[0],r[1],r[2],r[3]]
			var lines:=PackedStringArray(["每日限签一方  ·  可与今日加单同时完成" if s.chapter.is_empty() else "七夜主线  ·  黑市、剧情委托和加单每夜限选一份"])
			var items: Array=[]
			var active:Dictionary=s.story.deal
			var mode:="contacts"
			for i in 2:
				lines.append("\n%s    信任 %d"%[sim.PARTNERS[i],r[4+i]])
				if active.is_empty():
					var why:String=sim.market_block(i)
					lines.append("%s    +฿%d   ·   暴露 +%d"%[["45 分钟内青轮 2 批","55 分钟内红匣 3 批"][i],sim.quote(i),[5,14][i]])
					if why=="":
						items.append([["签阿莲","签坤哥"][i],"deal"+str(i),[GOLD,TEAL][i]])
						mode+=str(i)
					else:
						lines.append(why)
				elif active.who==i:
					var state:String={"active":"交付中","expired":"失约","won":"已结清"}[active.status]
					lines.append("%s  ·  %s %d/%d 批   +฿%d"%[state,["青轮","红匣"][i],mini(s.paid[i]-active.base,2+i),2+i,0 if active.status=="expired" else active.bonus])
			lines.append("\n履约  信任 +9 / 另一方 −4    失约  信任 −12 / 暴露 +6")
			lines.append("暴露 60 停接新约，80 停工一小时。午夜街坊帮忙降温。")
			if not s.history.is_empty():
				var last:Dictionary=s.history.back()
				lines.append("\n上次  ·  "+sim.STORIES[last.kind][0]+"  /  "+last.result)
			card_body.text="\n".join(lines)
			items.append(["关闭","close",INK])
			set_actions(mode,items)
		"orders":
			card_title.text = "巷尾订单板"
			badge.text = "每天限选一份   ·   到期只失去奖金" if s.chapter.is_empty() else "黑市、剧情委托和加单每夜限选一份"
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
						details.append(sim.order_block(i))
				details.append("接单即计时，仅统计接单后交付的批次。")
				card_body.text = "\n".join(details)
				set_actions(key,items)
			else:
				var o: Dictionary = sim.cfg.offers[s.order.kind]
				badge.text = sim.order_text()
				card_body.text = "%s   ·   奖金 ฿%d\n青轮 %d/%d 批    红匣 %d/%d 批\n普通订单按原价另结。\n到午夜可再次接单。" % [o.name,o.bonus,sim.order_count(0),o.goal[0],sim.order_count(1),o.goal[1]]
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
				lines.append("最近  ·  "+sim.STORIES[s.history.back().kind][0]+"  /  "+s.history.back().result)
			card_body.text = "\n".join(lines)
			set_actions(view,[["从备份恢复","confirm_backup",INK]])
		"load","backup":
			card_title.text = "读取上一份备份" if view=="backup" else "读取存档"
			badge.text = "读档前世界继续运行"
			card_body.text = "成功读取将替换当前未保存进度。\n读取失败会保留本局。"
			set_actions(view,[["确认读取","read_"+view,GOLD],["返回","close",INK]])

var display_face := FontVariation.new()
var strong := FontVariation.new()
var slide: Tween

func skin(p: PanelContainer, kind: String) -> void:
	var frame:=style(Color.TRANSPARENT,Color.TRANSPARENT,16,0)
	frame.shadow_size=0
	p.add_theme_stylebox_override("panel",frame)
	p.draw.connect(func(): paint(p,kind))

func ramp(p: Control, at: Vector2, extent: Vector2, a: Color, b: Color, vertical:=false, slant:=0.0) -> void:
	var w:=Vector2(extent.x,0)
	var h:=Vector2(-slant,extent.y)
	var colors:=PackedColorArray([a,a,b,b] if vertical else [a,b,b,a])
	p.draw_polygon(PackedVector2Array([at,at+w,at+w+h,at+h]),colors)

func palm(p: Control, base: Vector2, tall: float, lean: float) -> void:
	var dark:=Color("221633")
	var crown:=base+Vector2(lean,-tall)
	p.draw_colored_polygon(PackedVector2Array([base-Vector2(3,0),base+Vector2(2,0),crown+Vector2(1,0),crown-Vector2(1,0)]),dark)
	for i in 9:
		var axis:=Vector2.from_angle(-3.8+0.55*i)
		var end:=axis*tall*(0.38+0.065*(i%3))
		var points:=PackedVector2Array()
		for j in 13:
			var f:=float(j)/12
			points.append(crown+end*f+Vector2(0,tall*0.23*f*f))
		for j in range(12,-1,-1):
			var f:=float(j)/12
			points.append(crown+end*f+Vector2(0,tall*0.23*f*f)+axis.orthogonal()*sin(PI*f)*(2 if j%2==0 else 5))
		for j in range(1,12):
			p.draw_line(points[j],points[25-j],dark,1.8,true)

func paint(p: PanelContainer,kind: String) -> void:
	var w:=p.size.x
	var h:=p.size.y
	var deep:=Color("140e28f5")
	var pink:=Color("fa5c9c")
	var peach:=Color("ffb476")
	var purple:=Color("71348e")
	if kind=="cover":
		ramp(p,Vector2.ZERO,p.size,Color("241333fd"),deep,true)
		ramp(p,Vector2.ZERO,Vector2(w,99),purple,pink,true)
		ramp(p,Vector2(0,55),Vector2(w,44),Color("ff527700"),peach,true)
		p.draw_circle(Vector2(w-85,53),33,Color("ffdc92"),true,-1,true)
		for j in 5:
			p.draw_rect(Rect2(w-119,54+j*6,68,1+j*0.55),Color("fb7894"))
		for j in 36:
			var ht:=6+(j*47%19)
			p.draw_rect(Rect2(j*w/36,100-ht,w/36+1,ht),Color("3b214b"))
		palm(p,Vector2(w-30,101),65,-17)
		palm(p,Vector2(w-51,101),43,10)
		ramp(p,Vector2(0,99),Vector2(w,2),peach,pink)
	elif kind=="identity":
		ramp(p,Vector2(10,0),Vector2(w-10,h),Color("3b1c53"),deep,false,10)
		ramp(p,Vector2(10,0),Vector2(67,h),pink,peach,true,10)
		ramp(p,Vector2(0,h-3),Vector2(w-11,3),peach,Color("fb4b9c00"))
	elif kind=="time":
		ramp(p,Vector2(12,0),Vector2(w-12,h),Color("241633eb"),deep,false,12)
		ramp(p,Vector2(0,h-3),Vector2(w,3),Color("682bd800"),TEAL)
	elif kind=="mission":
		ramp(p,Vector2.ZERO,p.size,deep,Color("1a102ac9"),false,14)
		for i in 3:
			ramp(p,Vector2(12+i*7,8),Vector2(4,h-16),peach,pink,true,9)
	elif kind=="quick":
		ramp(p,Vector2(12,0),Vector2(w-12,h),Color("271631"),Color("51234b"),false,12)
	else:
		ramp(p,Vector2.ZERO,p.size,Color("301b40fc"),deep,true)
		ramp(p,Vector2.ZERO,Vector2(w,4),peach,pink)

func chapter_refresh(g,level:int) -> void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	var in_street:bool=c.is_empty() and level==0 and not preview
	var saved:bool=in_street and (FileAccess.file_exists("user://seven.sav") or FileAccess.file_exists("user://seven.sav.bak"))
	third_story.visible=in_street
	third_story.text="继续第三章" if FileAccess.file_exists("user://penang.sav") or FileAccess.file_exists("user://penang-demo.sav") else "第三章试玩"
	enter_story.visible=in_street and not saved
	resume_story.visible=saved
	second_story.visible=in_street and (FileAccess.file_exists("user://sailom.sav") or FileAccess.file_exists("user://sailom.sav.bak"))
	restart.visible=saved
	tab.visible=not c.is_empty() and c.phase==""
	sheet.visible=not c.is_empty() and c.phase!=""
	if c.is_empty():
		if page_key!="":
			actions.show()
			ui.get_node("Controls").show()
		page_key=""
		return
	var ii:=c.has("act2")
	if ii and c.ending=="shut":
		order_button.hide()
	if ii and c.resigned:
		buttons.worker.text="顶班"
	else:
		buttons.worker.text="阿猜"
	if c.ready:
		stats.text="第 %d 夜    /    打烊"%c.night
	if c.phase!="":
		stats.text+="    暂停"
		event_box.hide()
		notice.hide()
		actions.hide()
		ui.get_node("Controls").hide()
		var key_page:String=c.phase+str(c.night)+c.ending+c.tool+str(c.swapped)+str(s.tick)
		if ii:
			key_page+=str(c.act2)
		if page_key!=key_page:
			page_key=key_page
			var entry:Array=g.campaign.menu(g)
			heading.text="SOI   17    /    第 %02d 夜     ·     %s"%[c.act2.night if ii else c.night,"已结账" if c.ready else "时间暂停"]
			if ii:
				heading.text="第二章    /    第 %02d 夜    ·    暂停"%c.act2.night
			page_title.text=entry[0]
			page_body.text=entry[1]
			for child in options.get_children():
				options.remove_child(child)
				child.queue_free()
			for item in entry[2]:
				button(options,item[0],"n_"+item[1],GOLD if options.get_child_count()==0 else TEAL)
		sheet.reset_size()
		var right:bool=c.phase in ["power","song","tape","dorm","repair_trust"] or c.phase=="recap" and c.tool in ["fan","stage"]
		sheet.position=Vector2(ui.size.x-sheet.size.x-20 if right else 20,94)
		return
	page_key=""
	actions.show()
	ui.get_node("Controls").show()
	tab.text=g.campaign.slip(s)
	tab.reset_size()
	tab.position=Vector2(20,ui.size.y-139)
	if ii:
		objective.visible=true
		objective.text=g.campaign.second.hint(c)
		status.text="押金待付 ฿%d   /   "%g.campaign.second.due(c.act2)+("巡回放映" if c.ending=="shut" else ("店主顶班" if c.resigned else g.task_text()))
		if notice.visible:
			notice.position.y=ui.size.y-198
		return
	if c.extra in ["rush","late","show"]:
		objective.text="加单   /   "+g.campaign.contract(s)
	elif s.story.deal.get("status")!="active" and s.order.get("status")!="active":
		objective.text="青轮 %d/3   红匣 %d/3    /    %s"%[g.campaign.count_batch(s,0),g.campaign.count_batch(s,1),"点租单可收班" if c.done else ("点机器派工" if c.night==1 else "约见 17:17")]
	status.text=g.task_text()+"   /   疲劳 %d%%"%int(s.fatigue/10)
	if notice.visible:
		notice.position.y=ui.size.y-198
