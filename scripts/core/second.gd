extends RefCounted

const TITLES:=["","桌上的录音电话","没有声音的电影","两张请柬","雨只下了二十六分钟","吃面","会说话的收条","最后一个名字"]
const NAMES:=["阿道","颂猜","小帕"]
const LOC:={"desk":[4,"东厅 · 窗边座"],"stall":[0,"街口 · 作业本"],"album":[4,"东厅 · 节目册"],"return_photo":[5,"放映间 · 还照片"],"phone":[4,"东厅 · 录音电话"],"long":[4,"东厅 · 长桌"],"file":[4,"东厅 · 账册"],"invite":[4,"东厅 · 河岸请柬"],"bowl":[4,"东厅 · 三只碗"],"dial":[4,"东厅 · 电话"],"show":[5,"放映间 · 旧放映机"],"left":[5,"放映间 · 左推子"],"right":[5,"放映间 · 右推子"],"amp":[5,"放映间 · 功放"],"lead":[5,"放映间 · 左麦"],"duet":[5,"放映间 · 右麦"],"mic":[5,"放映间 · 话筒"],"curtain":[5,"放映间 · 幕布"],"van2":[3,"后巷 · 片箱"],"chairs":[3,"后巷 · 蓝凳"],"pay":[1,"主厅 · 吧台"],"sign":[2,"地下室 · 茶几"],"mail":[0,"街口 · 挂号信"],"lamp":[0,"街口 · 水果摊"],"photo":[5,"放映间 · 老客"]}
const COST:={"pay":12,"van2":9,"sign":8}
const RAIN:=23400
const END:=23920
const STEPS:=["phone","long","show","mix","file","choice","lead","duet","prep","rain","bowl","mic","curtain","voice","proof","advance","mail","puppet","dial","free"]
const PHASES:=["","ii_open","ii_plan","ii_here","ii_storm","ii_result","ii_night","ii_end","ii_self","ii_confirm"]

func fresh()->Dictionary:
	return {"night":0,"step":"","spot":"","paid":0,"pledge":0,"mix":0,"hire":"","helper":false,"tape":false,"met":"","answered":false,"reserved":0,"source":"","grant":0,"holder":"阿道","call":"","next":"","late":false,"used":false,"extra":false,"side":"","photo":"","lamp":false,"borrowed":false,"found":false,"cue":0,"mismatch":false,"bags":0,"opening":0,"net":0,"record":0,"transfer":{}}

func open(g)->void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	if not c.has("act2"):
		c.act2=fresh()
	var d:Dictionary=c.act2
	d.night+=1
	c.night=s.last_day+1
	c.done=false
	c.ready=false
	c.extra=""
	c.repair=false
	c.window=0
	c.base=s.paid.duplicate()
	d.used=false
	d.extra=false
	d.spot=""
	d.opening=s.cash
	d.step=["","phone","show","choice","prep","bowl","mic","mail"][d.night]
	d.side="lamp" if d.night==2+s.seed%2 else ("photo" if d.night==6 else "")
	s.tick=s.last_day*g.DAY+19200
	s.speed=1
	s.next_event=s.tick+800
	if d.night==3 and d.late:
		s.tick+=240
	if c.tool=="stage" and c.ending!="shut":
		g.book("stage-%d"%c.night,"暖场演出",350)
	c.phase="ii_open"
	g.campaign.checkpoint=""
	g.campaign.dirty=true

func due(d:Dictionary)->int:
	return 1000*(3-(d.paid&1)-((d.paid>>1)&1)-((d.paid>>2)&1))

func owner(c:Dictionary)->String:
	return "坤哥" if c.ending=="khun" else "阿莲"

func venue(c:Dictionary,k:String)->int:
	if c.ending=="shut":
		return 3 if k in ["van2","chairs","show","left","right","amp","lead","duet","mic","curtain","photo","return_photo"] else 0
	return LOC[k][0]

func label(c:Dictionary,k:String)->String:
	if c.ending=="shut":
		return ("后巷" if venue(c,k)==3 else "棚下")+" · "+LOC[k][1].get_slice(" · ",1)
	return LOC[k][1]

func tasks(c:Dictionary)->Array:
	var d:Dictionary=c.act2
	match d.step:
		"mix":
			return ["left","right"] if d.mix==0 else (["right"] if d.mix==1 else ["left"])
		"choice":
			return ["chairs","invite","amp"]
		"rain":
			var a:=[]
			if not d.answered:
				a.append("pay")
			if not d.tape:
				a.append("van2")
			if d.met=="":
				a.append("sign")
			return a
		"proof","advance":
			return ["file"]
		"voice":
			return ["mic"]
		"puppet":
			return ["long"]
		"free","prep":
			return []
	return [d.step]

func hint(c:Dictionary)->String:
	var d:Dictionary=c.act2
	if d.step=="prep":
		return "点左下安排   /   19:30 接车"
	if d.step=="free":
		return "点左下安排收班" if d.side=="" else "可收班    /    支线 · "+label(c,d.side)
	var list:=PackedStringArray()
	for k in tasks(c):
		list.append(label(c,k))
	return "  /  ".join(list) if not list.is_empty() else "安排 · 等到雨停"

func slip(s:Dictionary)->String:
	var d:Dictionary=s.chapter.act2
	var stamp:String="还剩 %d 分钟"%ceili((END-s.tick%28800)/20.0) if d.step=="rain" else TITLES[d.night]
	return "安排    /    第二章   %d    ·    %s"%[d.night,stamp]

func pulse(g)->void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	var d:Dictionary=c.act2
	var now:int=s.tick%g.DAY
	if now>=g.DAY-1:
		if d.step=="free":
			finish(g)
		else:
			s.tick-=1
		return
	if d.step=="prep" and now>=23200:
		s.speed=1
		if now==23200:
			g.message="电台报雨  ·  十分钟后接车"
		if now>=RAIN:
			d.step="rain"
			d.tape=d.helper
			g.campaign.change_phase(c,"ii_storm")
	elif d.step=="rain":
		s.speed=1
		if now==23780:
			g.message="司机合上了半边尾门"
		if now==23880:
			g.message="阿道开始数人"
		if now>=END:
			if d.met=="":
				d.met="miss"
				g.change(5 if c.ending=="khun" else 4,-12)
				g.change(0,6)
			if d.reserved:
				g.book("released","退回未发押金",d.reserved)
				d.reserved=0
			d.step="free"
			c.done=true
			g.campaign.change_phase(c,"ii_result")
	elif not s.pending.is_empty():
		if s.tick>=s.pending.due:
			g.finish_event(false,true)
	elif d.step=="free" and d.night not in [4,5,7] and c.ending!="shut" and c.window==0 and now<27800 and s.tick>=s.next_event:
		g.campaign.ambient(g)

func finish(g)->void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	var d:Dictionary=c.act2
	if not s.pending.is_empty():
		g.finish_event(false,s.tick>=s.pending.due)
	g.assign(-1)
	s.tick=c.night*g.DAY
	g.settle_deal()
	s.fatigue=0
	s.story.pause_until=0
	g.close_day()
	d.net=s.cash-d.opening
	c.ready=true
	d.side=""
	if d.night==7:
		d.transfer={"city":"槟城","route":d.call,"debts":due(d),"sponsor":d.source,"first_show":d.grant,"holder":d.holder,"reel":d.tape,"photo":d.photo,"desk":d.lamp,"crew":d.paid,"pledge":d.pledge}
	g.campaign.change_phase(c,"ii_end" if d.night==7 else "ii_night")

func timing(s:Dictionary,k:String)->String:
	var n:int=ceili((s.tick%28800)/20.0)+COST[k]
	return "%d 分钟   ·   预计 %02d:%02d 办完"%[COST[k],n/60,n%60]

func menu(g)->Array:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	var d:Dictionary=c.act2
	var title:String=TITLES[d.night]
	var note:=""
	var a:=[]
	var closed:bool=c.ending=="shut"
	var ally:String=owner(c)
	match c.phase:
		"ii_open":
			note=["",c.account+"\n雨刚停，红灯还在闪。纸条上写着「给接手的人听」。","帕姨从器材车上扯下一块白布。\n「把灯关了。等会儿，先别听我说话。」","两张请柬，只有一套音响。\n街坊在后巷摆凳子，河岸把订金压在杯底。","19:30 到，19:56 走。三处要花 29 分钟。\n发款 12 分，取带 9 分，见证 8 分。","小梅把三只碗扣在桌上。\n谁拿到钱，谁就把自己的碗翻过来。","银幕上是一张空收条。阿道走到话筒前。\n「他们可以不读吗？」","一封挂号信退回了曼谷。\n槟城的邮戳下面，是前老板的签名。"][d.night]
			if closed:
				note+="\n店已上锁。街口摆桌，后巷放映。场务每夜 ฿440。"
			elif c.resigned:
				note+="\n阿猜已离职，离开工厂时自动暂停顶班。"
			if d.night==3 and d.late:
				note+="\n替酒保搬箱子，开场晚了 12 分钟。"
			if d.night==4 and d.helper:
				note+="\n排练成功，帕姨会代取原带。"
			a=[["开场   /   "+hint(c),"ii_back"],["保存并回街道","leave"]]
		"ii_plan":
			title="今晚的安排   /   "+title
			note=hint(c)+"\n押金未付 ฿%d    ·    已装袋 ฿%d"%[due(d),d.reserved]
			if d.side!="" and d.step!="free":
				note+="\n支线   /   "+label(c,d.side)
			if d.step=="prep":
				note+="\n吧台 12 分  /  后巷 9 分  /  旧账 8 分"
				if d.reserved:
					a.append(["取回信封","release"])
				elif s.cash>=1000:
					a.append(["预装押金   ·   每封 ฿1,000","reserve"])
				a.append(["推进到 19:30   ·   保留值守","fast"])
			elif d.step=="rain":
				note+="\n19:56 截止，查看安排时停表。"
				a.append(["放弃余下会面，等到雨停","fast"])
			elif d.step=="free":
				if closed and not d.extra and not (d.night==5 and d.helper and d.met!="" and d.met!="miss" and d.answered):
					a.append(["加演一场   +฿350","extra"])
				a.append(["收班   /   结束本夜" if d.side=="" else "收班   /   放弃未完成支线","close2"])
			a.append(["回到现场","ii_back"])
			a.append(["保存并回街道","leave"])
		"ii_storm":
			note="小梅扶住了雨棚。电话响了三次。\n「我去扶梯子。你先见谁？」\n"+("帕姨已接车。原带在她手里。" if d.tape else "三处同时计时。19:56 前必须办完。")
			a=[["开始   /   单倍速","ii_back"]]
		"ii_result":
			note=("原带   「老板，照纸念？那你先把钱摆上来啊。」\n前老板   「再来一遍。念到签就停。」" if d.tape else "车开走了。第六夜可以让出委托，追回原带。")+"\n"+{"yes":"会计取得核账席位。","no":"拒签。信任 −6，可独立核账。","miss":"撕碎的回执压在杯底。信任 −12，暴露 +6。"}[d.met]
			a=[["雨停了","ii_back"]]
		"ii_night":
			note=["","阿道把河岸酒水单翻过来。三个人名，已结清。\n小梅在招工启事背面写下「押金多少？」","空盒背面写着「当晚借放映队试音」。\n第四夜，器材车会再来一次。","帕姨用红笔在挂历上圈出两个时间。\n19:30 到，19:56 走。","小梅摘下耳机。「他念第二遍了吗？」","「念了。他说，念完就还宿舍钥匙。」\n阿道说，那天她就睡在门口。","那张工单上，有一个阿道一直念不准的名字。"][d.night]
			note+="\n本夜收支 ฿%+d    /    尚欠 ฿%d"%[d.net,due(d)]
			a=[["下一夜","next2"],["保存并回街道","leave"]]
		"ii_self":
			note="对方叫出了前老板的名字。\n「下周还是你带班吗？」"
			a=[["纠正他   /   收到工牌","badge"],["保持沉默   /   讨薪者等在码头","silent"]]
		"ii_end":
			title="下一站   /   槟城"
			note="「你们问的那个人，昨晚还在我这儿领工钱。」\n"+d.next+"\n欠款 ฿%d   /   工单在%s手中"%[due(d),d.holder]
			if d.grant:
				note+="\n%s垫付 ฿%d，掌握首演排期。"%[d.source,d.grant]
			a=[["第三章  /  台下那双手","third"],["保存并回街道","leave"]]
		"ii_confirm":
			note="当事人同意后，钱直接交到他们手上。\n首演交由%s安排。店铺现金不增加。"%ally
			a=[["确认垫款 ฿%d"%due(d),"grant"],["保留排期","independent"]]
		"ii_here":
			title=label(c,d.spot)
			match d.spot:
				"phone":
					note="阿猜   「三千铢退清了。我替他们三个签。」\n阿道把湿纸贴上玻璃，领款栏全是空的。\n"+("长途车站的广播响起。" if c.resigned else "阿猜停在门槛上。")+"「后头还有一句。」"
					a=[["叫他们进来","hear"]]
				"long":
					if d.night==7:
						note="阿道从帆布包里拿出一只布袋木偶。\n「我爸在槟城演了一辈子的戏。\n台下的人，连他的手都看不见。」"
						a=[["木偶向长桌鞠了一躬","bow"]]
					else:
						note="阿道   「明天搬出去，那一千铢能不能拿走？」\n前老板交给房东的订金，又从三个人的工钱里扣过。"
						a=[["请三个人在信封上留名","names"]]
						if s.cash>=105:
							a.append(["先请他们吃面   −฿105","noodles"])
				"show":
					note="银幕上的两个人还在吵，帕姨却闭上了嘴。\n「你以为人家记得他的声音？他们记得的是我。」"
					a=[["接通双卡座","project"]]
				"left","right":
					var offset:int=0 if d.spot=="left" else 3
					note=("电话留言" if not offset else "义演排练带")+"   /   喇叭  00:%02d   ·   换面！  00:%02d"%[d.cue+offset,d.cue+offset+2]
					if not d.mix:
						a=[["标记喇叭声，推起这一轨","fade"]]
					else:
						note+="\n另一轨的喇叭在 00:%02d。将这一轨对齐。"%(d.cue+3-offset)
						if d.mismatch:
							note+="\n帕姨摇了摇头。「听，还是两声。」"
						a=[["提前三秒","earlier"],["原位叠放","same"],["延后三秒","later"]]
				"file":
					if d.night==2:
						note="Som把旧节目单摊开。「义演那晚，借双卡座。」" if c.table=="keep" else "桌子卖了。酒保记得是谁借走双卡座。"
						a=[["收起节目单" if c.table=="keep" else ("帮酒保收器材   /   用掉委托" if g.campaign.available(s) else "明晚搬箱子   /   晚开 12 分钟"),"archive"]]
					elif d.step=="proof":
						note="指定会计拉开公文包，等着收走工单。" if d.met=="yes" else "阿道把工单压在账本上。原件由她保管。"
						if d.tape:
							a.append(["核对原带、工单和账本","audit2"])
						elif g.campaign.available(s) or closed:
							a.append(["追回原带   /   放弃本夜委托","recover"])
						a.append(["中止核账，阿道带走工单","stop2"])
					else:
						note=ally+"   「我只要下一站第一晚。」\n未清押金 ฿%d"%due(d)
						if due(d)>0:
							a.append(["问工人愿不愿意接受垫款","offer2"])
						a.append(["自己承担，保留排期","independent"])
				"chairs","invite","amp":
					note="音响只有一套。兑现排练，帕姨明晚才能替你接车。"
					if d.spot=="invite":
						a.append(["散客包桌 +฿1,200" if c.ending=="lian" else "河岸包桌 +฿1,200","club2"])
					elif d.spot=="chairs":
						a.append(["帮街坊架幕   /   亲自排练","street2"])
					elif s.cash>=900:
						a.append(["另雇音响班 −฿900   /   两场都办，包桌 +฿1,200","both2"])
					else:
						note+="\n另雇音响班要 ฿900。"
				"lead","duet":
					note="帕姨先配丈夫，阿道再接妻子的词。\n把这支麦递给谁？"
					a=[["帕姨","aunt"],["阿道","dao"]]
				"pay","van2","sign":
					note=timing(s,d.spot)+"\n19:56 截止，办事时其他两处同时走表。"
					if s.tick%28800+COST[d.spot]*20>=END:
						note+="\n已经赶不上了。"
					elif d.spot=="pay":
						for i in range(mini(3,int(maxi(0,s.cash+d.reserved)/1000)),-1,-1):
							a.append(["当面付 %d 人   /   余款分期"%i,"cash"+str(i)])
					elif d.spot=="van2":
						a.append(["核对背面标记，接下原带","fetch"])
					else:
						a=[["签字   /   指定会计核账","yes"],["拒签   /   信任 −6","no"]]
				"bowl":
					note=("阿道当众敲响搪瓷碗。" if not d.answered else "阿猜把有毛刺的那双筷子留给自己。")+"\n"
					for i in 3:
						note+=NAMES[i]+(" 已收   " if d.paid&(1<<i) else " ฿1,000   ")
					for i in 3:
						if not d.paid&(1<<i) and s.cash>=1000:
							a.append(["付给"+NAMES[i]+"   −฿1,000","give"+str(i)])
					if due(d) and (d.pledge|d.paid)!=7:
						a.append(["和其余工人约定分期","promise2"])
					a.append(["把面吃完","sup"])
				"mic":
					note=["阿道把话筒接过去。\n「我念自己的名字。」","颂猜   「一千。名字就不说了。」","小帕把收条翻过去。\n最后一段录音里，阿道念的是巡演器材收货人。"][d.record]
					a=[["打开话筒" if d.record!=2 else "关掉话筒，尊重沉默","voice2"]]
				"curtain":
					note="空白收条投在幕上。小帕还没点头。"
					a=[["调亮投影","light2"]]
				"mail":
					note="退件章下压着签名，收件人是阿道。\n她念出了父亲在槟城用的艺名。"
					a=[["把信递给阿道","letter"]]
				"dial":
					note="听筒里传来木头互相磕碰的声音。\n谁来接这通电话？"
					a=[["交给阿道   /   找父亲","father"],["自己接听","self2"]]
					if d.grant or c.ending in ["crew","lian","khun"]:
						a.append(["递给合伙人   /   演出合约","partner2"])
				"lamp":
					note="水果摊大叔想借门灯，女儿还趴在纸箱上写作业。"
					a=[["去搬一张桌子","lend"],["留给散客   +฿80","decline"]]
				"desk":
					note="靠窗的散客还没来。让出桌位就少收一桌酒水钱。\n桌子搬到街口后，记得把灯打开。"
					a=[["搬去棚下","carry"],["保留桌位   +฿80","decline"]]
				"stall":
					note="最后三只芒果。女孩摸黑在作业本上画了盏灯。"
					a=[["拧亮灯泡   /   街坊 +4","lightdesk"]]
				"photo":
					note="常客在工单上认出了过世的哥哥。"
					a=[["看照片背面的日期","picture"],["请他留个号码","number"]]
				"album":
					note="相纸背面写着「五月十七，第二场」。\n节目册夹着两张票根。他说哥哥从不站在台前。"
					a=[["五月十七 · 午场主唱","matinee"],["五月十七 · 夜场场务","evening"]]
				"return_photo":
					note="节目册第二场的场务栏里有他哥哥的名字。\n「原来是他替我爸挂的那块幕。」"
					a=[["把照片还给他，收下翻印件","keep_copy"]]
			a.append(["先离开","ii_back"])
	return [title,note,a]

func pay(g,i:int)->void:
	var d:Dictionary=g.s.chapter.act2
	if d.paid&(1<<i) or g.s.cash<1000:
		return
	g.book("refund-"+str(i),NAMES[i]+" · 押金",-1000)
	d.paid|=1<<i
	d.pledge&=7^(1<<i)

func choose(g,k:String)->bool:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	var d:Dictionary=c.act2
	if c.phase=="":
		if k=="book":
			g.campaign.change_phase(c,"ii_plan")
			return true
		if not k.begins_with("spot_"):
			return false
		var target:=k.substr(5)
		if target not in tasks(c) and (target!=d.side or target==""):
			return false
		d.spot=target
		g.campaign.change_phase(c,"ii_here")
		return true
	if not g.campaign.allowed(g,k):
		return false
	g.campaign.dirty=true
	c.phase=""
	match k:
		"ii_back":
			pass
		"next2":
			open(g)
		"close2":
			finish(g)
		"reserve":
			d.reserved=mini(3,int(s.cash/1000))*1000
			d.bags+=1
			g.book("reserve-"+str(d.bags),"预装押金",-d.reserved)
			c.phase="ii_plan"
		"release":
			g.book("release-"+str(d.bags),"拆封",d.reserved)
			d.reserved=0
			c.phase="ii_plan"
		"fast":
			var ticks:int=(RAIN if d.step=="prep" else END)-s.tick%g.DAY
			for j in ticks:
				g.step()
		"extra":
			g.book("encore-"+str(d.night),"放映队加演",350)
			d.extra=true
		"hear":
			d.step="long"
		"names","noodles":
			if k=="noodles":
				g.book("supper","三碗面",-105)
				g.change(3,4)
			d.step="free"
		"project":
			d.step="mix"
			d.cue=14+int(s.seed%5)
		"fade":
			d.mix=1 if d.spot=="left" else 2
		"earlier","same","later":
			d.mismatch=k!=("earlier" if d.spot=="right" else "later")
			if d.mismatch:
				c.phase="ii_here"
			else:
				d.mix=3
				d.step="file"
				g.message="两声喇叭合成了一声。去找双卡座的借据。"
		"archive":
			if c.table!="keep":
				d.late=not g.campaign.available(s) and c.ending!="shut"
				d.used=true
			d.step="free"
		"street2","club2","both2":
			d.hire=k
			if k=="both2":
				g.book("sound","外借音响",-900)
			if k!="street2":
				g.book("supperclub","包桌",1200)
			d.step="free" if k=="club2" else "lead"
		"aunt","dao":
			if d.step=="lead" and k=="aunt":
				d.step="duet"
			else:
				d.helper=d.step=="duet" and k=="dao"
				d.step="free"
				g.message="帕姨答应明晚接车" if d.helper else "错过了接词，明晚自己接车"
		"yes","no","fetch","cash0","cash1","cash2","cash3":
			if k=="fetch":
				d.tape=true
			elif k in ["yes","no"]:
				d.met=k
				if k=="no":
					g.change(5 if c.ending=="khun" else 4,-6)
			else:
				if d.reserved:
					g.book("unseal","当面拆封",d.reserved)
					d.reserved=0
				for i in int(k.right(1)):
					pay(g,i)
				d.answered=true
				d.pledge=7^d.paid
			for j in COST[d.spot]*20:
				g.step()
		"give0","give1","give2":
			pay(g,int(k.right(1)))
			c.phase="ii_here"
		"promise2":
			d.pledge=7^d.paid
			c.phase="ii_here"
		"sup":
			d.step="free"
		"voice2":
			d.record+=1
			d.step=["","curtain","voice","proof"][d.record]
		"light2":
			d.step="voice"
		"recover":
			d.tape=true
			d.used=true
			g.message="原带 · 「再来一遍，念到签就停。」"
			c.phase="ii_here"
		"audit2","stop2":
			if k=="audit2" and d.met=="yes":
				d.holder="会计"
			d.step="advance" if due(d)>0 else "free"
			if d.step=="advance":
				c.phase="ii_here"
		"offer2":
			c.phase="ii_confirm"
		"grant","independent":
			if k=="grant":
				d.grant=due(d)
				d.source=owner(c)
				d.paid=7
				d.pledge=0
			d.step="free"
		"letter":
			d.step="puppet"
		"bow":
			d.step="dial"
		"self2":
			c.phase="ii_self"
		"father","partner2","badge","silent":
			d.call=k
			d.next={"father":"阿道先去戏棚。"+("另一位工人随行。" if due(d)>0 else ""),"partner2":"先谈首演合约。","badge":"一张工牌寄到了店里。","silent":"讨薪的三个人在码头等你。"}[k]
			d.step="free"
			finish(g)
		"lend":
			d.side="desk"
		"carry":
			d.borrowed=true
			d.side="stall"
		"lightdesk":
			d.lamp=true
			g.change(3,4)
			d.side=""
		"picture":
			d.side="album"
		"matinee":
			g.message="票根只有一孔，是第一场。再看看另一张。"
		"evening":
			d.found=true
			d.side="return_photo"
		"decline","number","keep_copy":
			if k=="decline":
				g.book("window-seat","窗边散客",80)
			else:
				d.photo="picture" if k=="keep_copy" else "number"
			d.side=""
	if not c.ready and d.step=="free" and not c.done:
		c.done=true
		s.next_event=s.tick+400
	return true

func valid(s:Dictionary)->bool:
	var c:Dictionary=s.chapter
	if not c.act2 is Dictionary or c.ending not in ["solo","shut","crew","lian","khun"]:
		return false
	var d:Dictionary=c.act2
	var defaults:=fresh()
	for k in defaults:
		if typeof(d.get(k))!=typeof(defaults[k]):
			return false
	if d.night<1 or d.night>7 or c.night-d.night not in [7,8] or c.night!=s.last_day+(0 if c.ready else 1):
		return false
	if c.phase not in PHASES or d.step not in STEPS or c.ready!=(c.phase in ["ii_end","ii_night"]):
		return false
	if c.ready and (s.tick%28800!=0 or (c.phase=="ii_end")!=(d.night==7)):
		return false
	if d.paid<0 or d.paid>7 or d.pledge<0 or d.pledge>7 or (d.paid&d.pledge)!=0 or d.reserved not in [0,1000,2000,3000] or (d.reserved and d.step not in ["prep","rain"]):
		return false
	if d.record<0 or d.record>3 or d.mix<0 or d.mix>3 or d.met not in ["","yes","no","miss"] or d.side not in ["","photo","lamp","desk","stall","album","return_photo"]:
		return false
	if c.phase=="ii_here" and (not LOC.has(d.spot) or (d.spot not in tasks(c) and d.spot!=d.side)):
		return false
	if d.step=="rain" and (d.night!=4 or s.tick%28800<RAIN or s.tick%28800>=END):
		return false
	if c.base.size()!=2:
		return false
	for i in 2:
		if not c.base[i] is int or s.paid[i]-c.base[i] not in [0,1,2,3]:
			return false
	return true
