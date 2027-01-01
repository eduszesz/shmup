pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--topshooter 2 players
--by eduszesz

function _init()
	t=0
	bio_bg=split"15,9,1,6"
	bio_p=split"-,15|9|10|15|9|4|4|2|13|5|1|0,15|1|10|13|9|5|13|5,15|6|6|13|10|7|9|4|1|0"
	exp_c=split"7,8,9,10"
	cartdata"eduszesz_topshooter"
	hiscore=dget(1)
	initialize()
	local pm=stat(6)
	if pm!="" then state,mon="game",pm=="0" end
	musict()
	menuitem(2,"1 player",function() load("topshooter.p8",nil,mon and "1" or "0") end)
end

function _update()
	t+=1
	local s=state
	if (s=="start" or s=="over" or s=="win") and (btnp(🅾️,0) or btnp(🅾️,1)) and (s!="win" or boss_warn<=0) then
		if s=="start" then state="game" else initialize() end
	end
	if s=="transition" then update_transition()
	elseif s!="start" and s!="over" then update_game() end
end

function _draw()
	local s,lv=state,level
	cls(bio_bg[flr((lv-1)/2)%4+1])
	local sx,sy=0,0
	if shake>0 then sx,sy=rnd(shake*2)-shake,rnd(shake*2)-shake end

	camera(sx,sy)
	if s=="transition" then draw_transition()
	else
		apply_biome_pal(lv) map(0,0,0,0,16,16) pal()
		if s!="start" and s!="over" then
			if s=="level" then draw_exit_arrow() end
			draw_game()
		end
	end
	camera()

	if s!="start" and s!="over" then
		if s!="win" then drhud() end
		for f in all(ftxt) do
			local x,y,tx=f.x,f.y,f.txt
			for d=-1,1,2 do print(tx,x+d,y,0) print(tx,x,y+d,0) end
			print(tx,x,y,f.c)
		end
	end

	if s=="start" then
		drlogo(6+flr(sin(t/90)+0.5))
		drbarc(74,73,"press 🅾️ to start",7)
		drbarc(86,81,"❎ shoot 🅾️ strafe",7)
		drbar(34,98,60,9)
		print("p1:grn",37,100,11)
		print("p2:blu",67,100,12)
		if hiscore>0 then
			local hs="hi:"..fmt_pts(hiscore)
			drbarc(110,#hs*4+3,hs,10)
		end
	elseif s=="over" or s=="win" then
		local w,s1,s2=s=="win","score:"..fmt_pts(score).."  lv:"..lv,"hi:"..fmt_pts(hiscore)
		local bw,by=max(93,max(#s1,#s2)*4+5),w and 44 or 50
		drbar(64-flr(bw/2),by,bw,w and 35 or 27)
		if w then cprint("victory!",by+3,10) by+=8 end
		cprint(s1,by+3,w and 7 or 10)
		cprint(s2,by+11,7)
		cprint("press 🅾️ to play again",by+19,7)
	end
end

function txtw(s)
	local w=0
	for i=1,#s do w+=ord(s,i)>=128 and 8 or 4 end
	return max(0,w-1)
end

function cprint(s,y,c) print(s,64-flr(txtw(s)/2),y,c) end
function drbarc(y,w,s,c) drbar(64-flr(w/2),y,w,9) cprint(s,y+2,c) end
function dbt(y,s,c) drbar(3,y,#s*4+3,9) print(s,5,y+2,c) end
function pal_all(c) for i=1,15 do pal(i,c) end end
function clr_lvl() bullets,smoke,enemies,explosions,sparks,dust,fumes,towers,drops={},{},{},{},{},{},{},{},{} end
function clr_old() old_towers,old_drops={},{} end
function drpts(l,c) for v in all(l) do pset(v.x,v.y,c or v.c) end end
function add_smk(x,y) add(smoke,{r=3,x=x,y=y}) end
function add_exp(x,y,r,tp) add(explosions,{x=x,y=y,r=r,typ=tp}) end
function add_sc(g)
	score=score>32767-g and 32767 or score+g
	if score>hiscore then hiscore=score dset(1,score) end
end
function merge(dst,src) for k,v in pairs(src) do dst[k]=v end end
function oob(x,y,lo,hi) return mid(lo,x,hi)!=x or mid(lo,y,hi)!=y end
function on_scr(e) return not oob(e.x,e.y,0,128-e.sz*8) end
function sfx_eng() if t%32==0 then sfx"10" end end

function mkp(id,pi,x,y)
	return {id=id,pi=pi,x=x,y=y,sp=1,dx=0,dy=0,h=10,max_h=10,t=15,inv=false,tsk="walk",dirx=false,diry=false,bx=1,bw=5,sz=1,frate=0}
end

function tgt(x,y)
	local best,bd=nil,9999
	for q in all(ps) do
		if q.h>0 then
			local d=distance(x,y,q.x,q.y)
			if d<bd then best,bd=q,d end
		end
	end
	return best,bd
end

function drplayers()
	for q in all(ps) do
		if q.h>0 then aniwalk(q,false,q.inv and t%4<2) end
	end
end

function drlogo(y)
	local ps=split"-1|1|0,0|1|0,1|1|0,1|-1|1,2|-1|1,0|-1|10"
	local function dw(g,x0,y0,s,st)
		for p in all(ps) do
			local o,e,cl=unpack(split(p,"|"))
			e+=s
			for i=0,#g-1 do
				for c=0,3 do
					if band(ord(g,i+1),shl(1,3-c))!=0 then
						local px,py=x0+(i\5)*st+c*s+o,y0+i%5*s+o
						rectfill(px,py,px+e,py+e,cl)
					end
				end
			end
		end
	end
	dw("offffoiiiooiohh",28,y+5,5,25)
	dw("ohoaoiioiioiiiooiiiooffffohnhooinji",6,y+39,3,17)
end

function initialize()
	music(mon and 0 or -1,0,3)
	state,level,maxenemy,ekilled,score,combo,combo_t,shake,pwr_t,pwr_lvl="start",1,10,0,0,1,0,0,0,0
	boss,boss_spawned,boss_warn,exit_dir,trans_dir,trans_off,hl,hr,ly,ry=nil,false,0,1,1,0,0,0,3,3
	ps={mkp(1,0,56,64),mkp(2,1,72,64)}
	clr_lvl() clr_old() ftxt={}
	mkmap(0,0) corrmap(0,0) mktower(0)
	had_towers=#towers>0
	for tx=7,9,2 do
		if not is_tile_safe(tx,8) then mset(tx,8,29) end
	end
end

function get_boss_type()
	return level==12 and "mega" or flr(level/2)%2==1 and "tank" or "heli"
end

function apply_biome_pal(lv)
	local s=bio_p[flr((lv-1)/2)%4+1]
	if s!="-" then
		local t=split(s,"|")
		for i=1,#t,2 do pal(t[i],t[i+1]) end
	end
end

function drbar(x,y,w,h)
	rrectfill(x+1,y+1,w,h,2,0)
	rrectfill(x,y,w,h,2,1)
	rrect(x,y,w,h,2,5)
end

function drpbar(x,y,w,h,lbl,bx,bw,bh,pct,cf,cl)
	drbar(x,y,w,h) print(lbl,x+3,y+2,cl or 7)
	local by,fw=y+3,bw*pct
	rectfill(bx,by,bx+bw-1,by+bh-1,0)
	if fw>=1 then rectfill(bx,by,bx+fw-1,by+bh-1,cf) end
end

function spr_out(s,x,y,w,fx,fy)
	pal_all(0)
	for d=-1,1,2 do spr(s,x+d,y,w,w,fx,fy) spr(s,x,y+d,w,w,fx,fy) end
	pal()
end

function dec_r(tb)
	for v in all(tb) do
		v.r-=1
		if v.r<0 then del(tb,v) end
	end
end

function update_game()
	shake=max(0,shake-0.5)
	if state=="win" then boss_warn=max(0,boss_warn-1)
	else
		combo_t=max(0,combo_t-1)
		if combo_t==0 then combo=1 end
		pwr_t=max(0,pwr_t-1)
		if pwr_t==0 then pwr_lvl=0 end
		for e in all(enemies) do e.flash=max(0,e.flash-1) end
		upplayer()
		if state=="transition" or state=="over" then return end
		updbullets() upenemies() dec_r(dust) uptowers() updrops()
	end
	dec_r(smoke) dec_r(explosions)
	for tb in all({sparks,fumes,ftxt}) do
		for v in all(tb) do
			v.t-=1 v.y+=v.dy v.x+=v.dx or sin(t/30)
			if v.t<0 then del(tb,v) end
		end
	end
end

function draw_game()
	for d in all(dust) do
		local x,y,r=d.x+rnd(4)-2,d.y+rnd(4)-2,d.r
		circfill(x,y,r,6) fillp(✽) circfill(x,y,r,15) fillp()
	end
	for d in all(drops) do
		if d.t>60 or t%6<3 then spr(d.sp,d.x,d.y+sin(t/20)) end
	end
	for e in all(enemies) do
		if e.typ=="heli" then
			local x,y=e.x,e.y
			fillp(0x5a5a.8) ovalfill(x+3,y+15,x+16,y+21,0) fillp()
		end
	end
	drenemies(false)
	for tw in all(towers) do
		local s,x,y=tw.sp+tw.ta,tw.x,tw.y
		if tw.flash>0 and t%2==0 then pal_all(7) else spr_out(s,x,y,1) end
		spr(s,x,y) pal()
	end
	drpts(fumes,13)
	drplayers()
	drenemies(true)
	for b in all(bullets) do
		local x,y,sp=b.x,b.y,b.sp
		if b.big then
			local cx,cy=x+4,y+4
			circfill(cx,cy,3,0) circfill(cx,cy,2,t%4<2 and 10 or 8) pset(cx,cy,7)
		else
			spr_out(sp,x,y,1)
			if b.pwr then pal(8,10) pal(14,9)
			elseif b.id==2 then pal(8,12) pal(14,1) end
			spr(sp,x,y) pal()
		end
	end
	drpts(sparks)
	for s in all(smoke) do circfill(s.x,s.y,s.r,7) end
	for ex in all(explosions) do
		circfill(ex.x,ex.y,ex.r,ex.typ=="sdr" and 8 or rnd(exp_c))
	end
end

function upplayer()
	local sp4,exk=split"3,7,1,5",split"2,3,0,1"[exit_dir]
	for q in all(ps) do
		if q.h>0 then
			if q.inv then
				q.t-=1
				if q.t<0 then q.t,q.inv=15,false end
			end
			local dx,dy,pi=0,0,q.pi
			local st=btn(🅾️,pi)
			for i=0,3 do
				if btn(i,pi) then
					if i<2 then dx=i*2-1 else dy=i*2-5 end
					if not st then q.sp=sp4[i+1] end
				end
			end
			if btn(❎,pi) and q.frate<=0 then
				if pwr_lvl!=1 or t%3==0 then sfx"0" end
				fire(q)
				q.frate=pwr_lvl==1 and 1 or pwr_lvl>=2 and 2 or 3
			end
			q.frate=max(0,q.frate-1)

			local px,py=q.x,q.y
			if hit(px+dx+1,py+1,5,5) then dx=0 end
			if hit(px+1,py+dy+1,5,5) then dy=0 end
			q.dx,q.dy=dx,dy

			for b in all(bullets) do
				if coll(q,b) and not b.id and q.h>0 then
					del(bullets,b)
					if not q.inv then
						q.inv,q.t,q.h,shake=true,15,q.h-1,max(shake,2.5)
						mksparks(q,rnd(5)+5)
						if q.h<1 then
							sfx"5" shake=max(shake,4)
							mkexplosions(q)
							q.x,q.y=-500,-500
							if not tgt(0,0) then
								music(-1,500) shake=0 state="over"
							end
						end
					end
				end
			end

			if q.h>0 then
				for e in all(enemies) do
					if e.typ!="heli" and coll(q,e) then
						local c=e.sz*4
						local kx,ky=sgn(px+4-e.x-c)*2,sgn(py+4-e.y-c)*2
						if not hit(px+kx+1,py+1,5,5) then px+=kx end
						if not hit(px+1,py+ky+1,5,5) then py+=ky end
					end
				end
				px,py=mid(0,px+dx,120),mid(0,py+dy,120)
				q.x,q.y=px,py
				local k=exit_dir
				if state=="level" and btn(exk,pi) and (k<3 and py or px)==(k%2==1 and 0 or 120) then
					start_transition(k,q)
					return
				end
			end
		end
	end
end

function updbullets()
	for b in all(bullets) do
		local x,y=b.x,b.y
		local nx,ny=x+b.dx,y+b.dy
		if (abs(x-b.ix)>10 or abs(y-b.iy)>10) and (hit(nx+2,y+2,2,2) or hit(x+2,ny+2,2,2)) then
			mksparks(b) del(bullets,b)
		else
			b.x,b.y=nx,ny
			if oob(nx,ny,-4,123) then del(bullets,b) end
		end
	end
end

function sbul(p,ox,oy,dx,dy,sp,ip,v,bg)
	v=v or 6
	local x,y=p.x+ox,p.y+oy
	add(bullets,{x=x,y=y,sp=sp,dx=dx*v,dy=dy*v,ix=x,iy=y,id=p.id,pwr=ip,big=bg,typ="bull",bx=2,bw=4,sz=1})
end

function aim_shot(e,ox,oy,tx,ty,spd)
	local vx,vy=tx-(e.x+ox),ty-(e.y+oy)
	local d=max(1,sqrt(vx*vx+vy*vy))
	sbul(e,ox,oy,vx/d,vy/d,43,false,spd)
end

function ring_shot(e,ox,oy,n,a0,spd)
	for i=0,n-1 do
		local a=a0+i/n
		sbul(e,ox,oy,cos(a),sin(a),43,false,spd,true)
	end
	shake=max(shake,1.5)
end

function fire(p,tg)
	if tg then aim_shot(p,3,3,tg.x+3,tg.y+3,6) add_smk(p.x+3,p.y+3) return end
	local k=p.sp<9 and flr((p.sp+1)/2) or p.sp==64 and (p.diry and 5 or 6) or p.dirx and 7 or 8
	local dx,dy,ox,oy,sox,soy,sp=unpack(split(split"0|-1|2|-4|5|0|9,-1|0|-2|-2|0|2|10,0|1|-2|4|2|8|9,1|0|2|1|8|5|10,0|-1|4|2|7|7|9,0|1|3|6|7|7|9,-1|0|0|3|6|7|10,1|0|7|4|9|7|10"[k],"|"))
	local ip=p.id and pwr_lvl>0
	sbul(p,ox,oy,dx,dy,sp,ip)
	if ip and pwr_lvl>=2 then
		for d=-1,1,2 do
			local s=0.32*d
			sbul(p,ox,oy,dx*0.95-dy*s,dy*0.95+dx*s,sp,true)
		end
	end
	add_smk(p.x+sox,p.y+soy)
end

function mktower(ox)
	for y=0,15 do for x=0,15 do
		if mget(ox+x,y)==88 then
			add(towers,{x=x*8,y=y*8,sp=35,h=6+flr(level/2),ta=0,flash=0,typ="tower",bw=7,sz=1})
			mset(ox+x,y,24)
		end
	end end
end

function hit_ent(o)
	if not on_scr(o) then return end
	for b in all(bullets) do
		if coll(o,b) and b.id then
			del(bullets,b) o.flash,o.h=3,o.h-1
			if o.typ=="sdr" then
				local nx,ny=mid(0,o.x+b.dx/3,120),mid(0,o.y+b.dy/3,120)
				if not hit(nx,o.y,7,7) then o.x=nx end
				if not hit(o.x,ny,7,7) then o.y=ny end
			end
			mksparks(o,rnd(5)+5)
			if o.h<=0 then return true end
		end
	end
end

function uptowers()
	local rate=max(35,62-level*3)
	for tw in all(towers) do
		tw.flash=max(0,tw.flash-1)
		local tg,d=tgt(tw.x,tw.y)
		if t%rate==0 and tg and d<52 then
			fire(tw,tg) sfx"4"
		end
		if hit_ent(tw) then
			mkexplosions(tw) on_kill(tw,3,true)
			if state=="game" then ekilled+=1 end
			del(towers,tw)
		elseif t%5==0 then tw.ta=(tw.ta+1)%8 end
	end
end

function mkenemies(ft)
	local ij=ft=="jipe" or (not ft and rnd()<min(0.25+level*0.07,0.6))
	local sz,off=ij and 2 or 1,ij and 16 or 10
	local x,y,dx,dy,s1,s2,fl=unpack(split(split"0|-1|0|1|5|64|0,0|130|0|-1|1|64|2,-1|0|1|0|7|66|0,130|0|-1|0|3|66|1"[flr(rnd(4))+1],"|"))
	x=x<0 and -off or x==0 and rnd(104)+8 or x
	y=y<0 and -off or y==0 and rnd(104)+8 or y
	add(enemies,{sp=ij and s2 or s1,x=x,y=y,dx=dx,dy=dy,h=ij and 4+flr((level-1)/2) or 2+flr((level-1)/3),ft=60,flash=0,tsk="walk",typ=ij and "jipe" or "sdr",dirx=ij and fl==1,diry=ij and fl==2,bw=7*sz,sz=sz})
end

function mkboss(typ)
	local b={typ=typ,boss=true,tsk="walk",ft=45,phase_t=40,burst=0,burst_t=0,atk=0,flash=0,entering=true,bx=1,bw=13,sz=2,dx=0,dy=0}
	if typ=="tank" then
		local cands={}
		for s=1,4 do for pos=2,12 do
			local tx,ty=s<3 and pos or s==3 and 1 or 13,s>=3 and pos or s==1 and 1 or 13
			local ok=true
			for k=0,3 do if not is_tile_safe(tx+k%2,ty+flr(k/2)) then ok=false end end
			local _,d=tgt(tx*8,ty*8)
			if ok and d>32 then add(cands,{s,tx*8,ty*8}) end
		end end
		local s,ex,ey=1,56,8
		if #cands>0 then s,ex,ey=unpack(rnd(cands))
		else for dy=0,2 do mset(7,dy,29) mset(8,dy,29) end end
		local r=split(split"0|-16|0|0.5|46|0|0,0|128|0|-0.5|46|1|0,-16|0|0.5|0|96|0|0,128|0|-0.5|0|96|0|1"[s],"|")
		merge(b,{h=50+level*9,tx=ex,ty=ey,x=s<3 and ex or r[1],y=s>=3 and ey or r[2],dx=r[3],dy=r[4],sp=r[5],diry=r[6]==1,dirx=r[7]==1})
	elseif typ=="mega" then
		merge(b,{h=300,x=48,y=-32,dy=0.45,tx=48,ty=8,sp=74,bx=3,bw=25,sz=4})
		for ty=0,7 do for tx=0,15 do if mget(tx,ty)!=24 then mset(tx,ty,29) end end end
		for i=1,4 do add_exp(16+rnd(96),8+rnd(30),10+flr(rnd(6)),"boss") end
	else
		local r=split(split"56|-20|98|0|0,56|132|98|1|0,-20|56|78|0|0,132|56|78|0|1"[flr(rnd(4))+1],"|")
		merge(b,{h=46+level*9,ang=rnd(1),tx=56,ty=32,x=r[1],y=r[2],sp=r[3],diry=r[4]==1,dirx=r[5]==1})
	end
	b.max_h,boss=b.h,b
	add(enemies,b)
	shake=max(shake,typ=="mega" and 6 or 3)
end

function set_tank_dir(e,dx,dy,spd)
	e.dx,e.dy,e.sp,e.dirx,e.diry=dx*spd,dy*spd,dy!=0 and 46 or 96,dx<0,dy<0
end

function tank_blocked(x,y)
	if oob(x,y,2,110) then return true end
	for ty=flr((y+1)/8),flr((y+14)/8) do
		for tx=flr((x+1)/8),flr((x+14)/8) do
			if fget(mget(tx,ty),0) then return true end
		end
	end
end

function aim_tank(e,spd,tg)
	tg=tg or tgt(e.x,e.y)
	if not tg then return end
	local ax,ay=tg.x-e.x,tg.y-e.y
	if abs(ax)>abs(ay) then set_tank_dir(e,sgn(ax),0,spd)
	else set_tank_dir(e,0,sgn(ay),spd) end
end

function do_burst(e,ox,oy,tx,ty,sox,soy,spd)
	e.burst_t-=1
	if e.burst_t<=0 then
		aim_shot(e,ox,oy,tx,ty,spd)
		add_smk(e.x+sox,e.y+soy)
		e.burst-=1 e.burst_t=7
	end
end

function update_tank(e)
	local en=e.h<e.max_h*0.5
	local spd,x,y=en and 0.65 or 0.5,e.x,e.y
	if en and t%6==0 then mkfumes(e) end
	sfx_eng()
	if e.entering then
		e.x,e.y=x+e.dx,y+e.dy
		if t%4==0 then mkdust(e) end
		if e.dx*(e.tx-e.x)<=0 and e.dy*(e.ty-e.y)<=0 then
			e.x,e.y,e.entering=e.tx,e.ty,false
		end
		return
	end
	local tg=tgt(x,y)
	e.ft-=1
	local nx,ny=x+e.dx,y+e.dy
	local blk=tank_blocked(nx,ny)
	if tg and (blk or e.ft<=0) then
		if blk then
			local odx,ody=e.dx==0 and 0 or sgn(e.dx),e.dy==0 and 0 or sgn(e.dy)
			local tx,ty=odx==0 and sgn(tg.x-x) or 0,odx!=0 and sgn(tg.y-y) or 0
			for d in all({{tx,ty},{-tx,-ty},{-odx,-ody}}) do
				set_tank_dir(e,d[1],d[2],spd)
				if not tank_blocked(x+e.dx,y+e.dy) then break end
			end
		else aim_tank(e,spd,tg) end
		e.ft=en and 35 or 50
	elseif not blk then
		e.x,e.y=nx,ny
		if t%5==0 then mkdust(e) end
	end
	e.phase_t-=1
	if tg and e.phase_t<=0 then
		aim_tank(e,spd,tg)
		local k=e.sp==46 and (e.diry and 1 or 2) or (e.dirx and 3 or 4)
		local dx,dy,ox,oy,sox,soy=unpack(split(split"0|-1|4|-3|7|0,0|1|4|12|7|16,-1|0|-3|4|0|8,1|0|12|4|16|8"[k],"|"))
		local v,sk,c=en and 4.1 or 3.4,en and 0.28 or 0.34,en and 0.96 or 0.94
		for s=-1,1 do
			local cc=s==0 and 1 or c
			sbul(e,ox,oy,dx*cc-dy*sk*s,dy*cc+dx*sk*s,43,false,v-abs(s)*0.3,true)
		end
		add_smk(e.x+sox,e.y+soy)
		shake=max(shake,1.5)
		e.phase_t=en and 38 or 55
	end
end

function update_mega(e)
	local en,x,y=e.h<e.max_h*0.5,e.x,e.y
	sfx_eng()
	if en then
		if not e.enr then
			sfx"12" e.enr,shake=true,max(shake,5)
			mkdrop(x+12,y+36,"hp") mkdrop(x+2,y+36,"pwr")
			add_exp(x+16,y+16,16,"boss")
		end
		if t%4==0 then mkfumes(e) end
	end
	if e.entering then
		e.y+=e.dy
		if t%4==0 then mkdust(e) end
		if e.y>=e.ty then e.y,e.entering,e.dx=e.ty,false,0.45 end
		return
	end
	e.dx=sgn(e.dx)*(en and 0.7 or 0.45)
	x+=e.dx
	if x<=6 or x>=90 then x,e.dx=mid(6,x,90),-e.dx end
	e.x,e.y=x,10+sin(t/120)*6
	if t%5==0 then mkdust(e) end
	local tg=tgt(x,y)
	if not tg then return end
	if e.burst>0 then
		local ox=e.burst%2==0 and 2 or 22
		do_burst(e,ox,20,tg.x+4,tg.y+4,ox+4,24,en and 3.8 or 3.1)
		return
	end
	e.phase_t-=1
	if e.phase_t<=0 then
		local m=e.atk%3
		if m==0 then
			-- 0.75 = para baixo no sistema de sin() do pico-8
			local n=en and 3 or 2
			for i=-n,n do
				local a=0.75+i*0.055
				sbul(e,12,26,cos(a),sin(a),43,false,en and 3.5 or 2.9,true)
			end
			add_smk(x+16,e.y+30) shake=max(shake,2)
		elseif m==1 then e.burst,e.burst_t=en and 5 or 3,1
		else
			ring_shot(e,12,12,en and 10 or 8,t/50,en and 2.5 or 2.1)
			if #enemies<3 then mkenemies"sdr" end
		end
		e.atk+=1 e.phase_t=en and 42 or 60
	end
end

function update_heli(e)
	local en,x,y=e.h<e.max_h*0.5,e.x,e.y
	local tg=tgt(x,y)
	if t%4==0 then sfx"7" end
	if en and t%5==0 then mkfumes(e) end
	local tx,ty,sp=e.tx,e.ty,0.9
	if not e.entering and tg then
		e.ang+=en and 0.011 or 0.008
		tx,ty,sp=mid(10,tg.x+cos(e.ang)*40,102),mid(12,tg.y+sin(e.ang)*34,94),en and 0.95 or 0.8
	end
	if e.entering or tg then
		local vx,vy=tx-x,ty-y
		local d=sqrt(vx*vx+vy*vy)
		if d>(e.entering and 2 or 1) then
			e.dx,e.dy=vx/d*sp,vy/d*sp
			x+=e.dx y+=e.dy e.x,e.y=x,y
		else e.entering=false end
	end
	-- helice: 78/110 horiz, 98/100 vert
	local ax,ay=tg and tg.x-x or e.dx,tg and tg.y-y or e.dy
	local h=abs(ax)>abs(ay)
	e.sp=(flr(t/2)%2==0) and (h and 78 or 98) or (h and 110 or 100)
	e.dirx,e.diry=h and ax<0,not h and ay<0
	if e.entering or not tg then return end
	if e.burst>0 then
		do_burst(e,4,4,tg.x,tg.y,8,8,en and 4 or 3.4)
		return
	end
	e.phase_t-=1
	if e.phase_t<=0 then
		if e.atk%2==0 then e.burst,e.burst_t=3,1
		else ring_shot(e,4,4,en and 8 or 6,t/60,en and 2.8 or 2.4) end
		e.atk+=1 e.phase_t=en and 46 or 62
	end
end

function has_los(x1,y1,x2,y2)
	for k=0.25,0.75,0.25 do
		if fget(mget((x1+(x2-x1)*k+4)/8,(y1+(y2-y1)*k+4)/8),0) then return false end
	end
	return true
end

function set_edir(e)
	local dx,dy=e.dx,e.dy
	if e.typ=="sdr" then e.dirx,e.diry,e.sp=false,false,dx!=0 and (dx>0 and 7 or 3) or (dy>0 and 5 or 1)
	else e.dirx,e.diry,e.sp=dx<0,dy<0,dx!=0 and 66 or 64 end
end

function upenemies()
	local dir,max_sim,sp_int,f_rate={-1,1},min(1+flr((level+1)/2),4),max(15,35-level*2),max(12,22-level)
	if state=="game" then
		if ekilled<maxenemy then
			if #enemies<max_sim and t%sp_int==0 then mkenemies() end
		elseif level%2==0 then
			if not boss_spawned then boss_spawned,boss_warn=true,60 sfx"9"
			elseif boss_warn>0 then
				boss_warn-=1
				if boss_warn==0 then mkboss(get_boss_type()) end
			elseif not boss then state,exit_dir="level",flr(rnd(4))+1 end
		else state,exit_dir="level",flr(rnd(4))+1 sfx"6" end
	end

	for e in all(enemies) do
		local tp=e.typ
		if hit_ent(e) then
			local x,y=e.x,e.y
			if e.boss then
				local mg=tp=="mega"
				for i=1,mg and 6 or 3 do
					add_exp(x+rnd(e.sz*8),y+rnd(e.sz*8),12+flr(rnd(mg and 10 or 6)),"boss")
				end
				if mg then
					on_kill(e,50,true,true)
					boss,boss_warn,state,enemies,bullets,shake=nil,45,"win",{},{},10
					music(-1) sfx"11" return
				end
				mkdrop(x-6,y+4,"hp") mkdrop(x+10,y+4,"pwr")
				on_kill(e,tp=="tank" and 10 or 15,true,true)
				shake,boss=max(shake,6),nil
				sfx"12"
			else
				mkexplosions(e)
				local j=tp=="jipe"
				on_kill(e,j and 2 or 1,j)
				ekilled+=1
			end
			del(enemies,e)
		elseif tp=="tank" then update_tank(e)
		elseif tp=="heli" then update_heli(e)
		elseif tp=="mega" then update_mega(e)
		else
			local x,y,os=e.x,e.y,on_scr(e) -- mudou
			local tg=tgt(x,y)
			if e.tsk=="fire" then
				if t%f_rate==0 and tg and os then fire(e) sfx"4" end -- mudou
				e.ft-=1
				if e.ft<=0 then
					e.tsk,e.ft="walk",60
					local v=rnd(dir)
					if rnd()<0.5 then e.dx,e.dy=v,0 else e.dx,e.dy=0,v end
				end
			end
			local hox=tp=="jipe" and 4 or 0
			if hit(x+e.dx+hox,y+hox,7,7) then e.dx,e.dy=0,rnd(dir) end
			if hit(x+hox,y+e.dy+hox,7,7) then e.dx,e.dy=rnd(dir),0 end
			set_edir(e)
			if tg and os and e.tsk=="walk" and has_los(x,y,tg.x,tg.y) then -- mudou
				local px,py=tg.x,tg.y
				if e.dx!=0 and abs(x-px)<7 then e.tsk,e.dx,e.dy="fire",0,sgn(py-y)
				elseif e.dx==0 and abs(y-py)<7 then e.tsk,e.dx,e.dy="fire",sgn(px-x),0 end
				set_edir(e)
			end
			if e.tsk=="walk" then
				e.x,e.y=x+e.dx,y+e.dy
				if tp=="jipe" then mkdust(e) end
			end
			if oob(e.x,e.y,-24,150) then del(enemies,e) end
		end
	end
end

function drenemies(air)
	for e in all(enemies) do
		if (e.typ=="heli")==air then aniwalk(e,true,e.flash>0 and t%2==0,air and sin(t/25)*1.5 or 0) end
	end
end

function aniwalk(p,ie,fl,oy)
	local sz,s,x,y=p.sz or 1,p.sp,p.x,p.y+(oy or 0)
	if (p.typ=="sdr" or p.id) and (p.dx!=0 or p.dy!=0) and t%8<4 and p.tsk=="walk" then s+=sz end
	if fl then pal_all(7)
	else
		spr_out(s,x,y,sz,p.dirx,p.diry)
		if ie and p.typ=="sdr" then pal(11,8)
		elseif p.id==2 then pal(11,12) pal(3,1) end
	end
	spr(s,x,y,sz,sz,p.dirx,p.diry) pal()
end

function on_kill(o,pts,hv,nd)
	local g=pts*combo
	add_sc(g)
	add_ftxt(o.x,o.y,"+"..fmt_pts(g),combo>=3 and 10 or 7)
	combo,combo_t,shake=min(combo+1,8),100,max(shake,hv and 3 or 1)
	if not nd and rnd()<(hv and 0.45 or 0.15) then mkdrop(o.x,o.y) end
end

function mkdrop(x,y,ft)
	local low=false
	for q in all(ps) do
		if q.h>0 and q.h<q.max_h*0.6 then low=true end
	end
	local ty=ft or ((low and rnd()<0.6) and "hp" or "pwr")
	add(drops,{x=mid(4,x,116),y=mid(4,y,116),typ=ty,sp=ty=="hp" and 32 or 33,t=240,bw=7,sz=1})
end

function updrops()
	for d in all(drops) do
		d.t-=1
		local hitp
		for q in all(ps) do
			if q.h>0 and coll(q,d) then hitp=q break end
		end
		if hitp then
			if d.typ=="hp" then
				hitp.h=min(hitp.h+3,hitp.max_h)
				add_ftxt(d.x,d.y,"+hp",hitp.id==2 and 12 or 11)
			else
				pwr_lvl,pwr_t=pwr_t>0 and 2 or 1,300
				add_ftxt(d.x,d.y,pwr_lvl>1 and "triple!" or "rapid!",pwr_lvl>1 and 9 or 10)
			end
			sfx"2" del(drops,d)
		elseif d.t<0 then del(drops,d) end
	end
end

function add_ftxt(x,y,txt,c)
	local w=#txt*4
	x,y=mid(4,x,124-w),mid(10,y,118)
	local dir=y>108 and -8 or 8
	for _=1,4 do
		local ov=false
		for f in all(ftxt) do
			if abs(f.y-y)<8 and x<f.x+#f.txt*4 and f.x<x+w then
				y,ov=mid(10,f.y+dir,118),true
			end
		end
		if not ov then break end
	end
	add(ftxt,{x=x,y=y,txt=txt,c=c,t=24,dy=-0.4,dx=0})
end

function mkexplosions(p)
	local ct=p.sz*4
	sfx"3"
	add_exp(p.x+ct,p.y+ct,p.sz>1 and 14 or 10,p.typ)
end

function mksparks(p,n)
	local rx,ry,c=p.sz*4,p.sz*4,8
	if p.typ=="bull" then
		c=13
		if p.dx==0 then ry=p.dy+4 else rx=p.dx+4 end
	end
	for i=1,n or 1 do
		add(sparks,{x=p.x+rx,y=p.y+ry,c=c,dx=rnd(2)-1,dy=rnd(2)-1,t=10})
	end
end

function mkdust(e)
	local x,y,sp=e.x,e.y,e.sp
	if e.typ=="mega" then
		add(dust,{x=x+6,y=y,r=5}) add(dust,{x=x+25,y=y,r=5})
		return
	end
	local dx,dy=7,-3
	if (sp==64 or sp==46) and e.diry then dx,dy=7,18
	elseif sp==66 or sp==96 then dx,dy=e.dirx and 18 or -3,7 end
	add(dust,{x=x+dx,y=y+dy,r=5})
end

function mkfumes(p)
	add(fumes,{x=p.x+rnd((p.sz or 2)*7)+2,y=p.y+8,t=10,dy=-1})
end

function drhud()
	local eh,by=123*min(ekilled/maxenemy,1),boss and 103 or 116
	rectfill(0,0,127,1,0)
	if eh>0 then rectfill(2,0,2+eh,1,state=="level" and t%8<4 and 11 or 10) end
	for j=1,2 do
		local q,x=ps[j],j*126-126
		local qh=q.h
		rectfill(x,2,x+1,127,0)
		if qh>0 then rectfill(x,127,x+1,127-125*qh/q.max_h,qh<=2 and t%6<3 and 8 or 10+j) end
	end
	local function mv(f,y,lo,hi)
		for q in all(ps) do
			if q.h>0 and q.x>=lo and q.x<=hi then
				if q.y<36 then f=1 elseif q.y>by-24 then f=0 end
			end
		end
		return f,y+mid(-10,(f>0 and by or 3)-y,10)
	end
	hl,ly=mv(hl,ly,0,52)
	hr,ry=mv(hr,ry,62,127)
	dbt(ly,"lv"..level.." "..fmt_pts(score),7)
	if combo>1 then dbt(ly+(ly<64 and 10 or -10),"x"..combo,10) end
	if pwr_t>0 then
		local pc=pwr_lvl>=2 and t%6<3 and 9 or 10
		drpbar(74,ry,50,9,pwr_lvl>=2 and "3x" or "rf",86,36,3,pwr_t/300,pc,pc)
	end
	if boss_warn>0 and t%12<8 then
		local gt=get_boss_type()
		local wt=gt=="mega" and "final boss!" or "warning: "..gt.."!"
		drbarc(26,#wt*4+5,wt,t%6<3 and 8 or 10)
	end
	if boss then
		local h,mh=boss.h,boss.max_h
		drpbar(14,114,100,10,boss.typ,36,75,5,max(0,h)/mh,h<mh*0.5 and t%4<2 and 10 or 8)
	end
end

function mkmap(mx,my)
	mx*=16 my*=16
	for cy=0,15 do for cx=0,15 do mset(mx+cx,my+cy,29) end end
	local tmp,mc=split"120,0,0,8,8,8,16,8,24,8",split"28,71,20,0,0,0,0,0,26,27,30,31,0,0,0,29"
	for cx=0,8,8 do for cy=0,8,8 do
		local i=flr(rnd(5))*2+1
		for y=0,7 do for x=0,7 do
			local v=mc[sget(tmp[i]+x,tmp[i+1]+y)+1]
			if v>0 then mset(mx+cx+x,my+cy+y,v) end
		end end
	end end
end

function corrmap(ox,oy)
	local ex,ey=ox+15,oy+15
	for y=oy,ey do for x=ox,ex do
		local sp=mget(x,y)
		if sp==31 and y<ey then mset(x,y+1,34)
		elseif sp==20 or sp==71 then
			local n,st=sp==20 and 1 or 2,sp==20 and 2 or 16
			for dy=0,n do for dx=0,n do
				if x+dx<=ex and y+dy<=ey then mset(x+dx,y+dy,sp+dx+dy*st) end
			end end
		end
	end end
end

function draw_exit_arrow()
	local k,s=exit_dir,3*sin(t/60)
	local v,pos=k<3,(k%2==1 and 10 or 102)+s
	local sx,x,y=v and 96 or 104,v and 56 or pos,v and pos or 56
	local function d(a,b) sspr(sx,16,8,8,x+a,y+b,16,16,k==3,k==2) end
	palt(15,true)
	pal_all(0)
	for a=-1,1 do for b=-1,1 do d(a,b) end end
	pal()
	if t%8<4 then pal(11,8) pal(6,9) end
	d(0,0)
	palt() pal()
end

function start_transition(k,lead)
	state,trans_dir,trans_off="transition",k,0
	local sp,dx,dy=unpack(split(split"1|0|-1,5|0|1,3|-1|0,7|1|0"[k],"|"))
	for q in all(ps) do
		q.sx,q.sy,q.tsk,q.sp,q.dx,q.dy=q.x,q.y,"walk",sp,dx,dy
	end
	old_towers,old_drops=towers,drops
	clr_lvl()
	boss,boss_spawned,boss_warn=nil,false,0
	mkmap(1,0) corrmap(16,0)
	local lx,ly,ltx,lty=find_safe_pos(k,lead.x,lead.y,-1,-1)
	lead.ex,lead.ey=lx,ly
	local o=ps[3-lead.id]
	local ox,oy=find_safe_pos(k,lead.x,lead.y,ltx,lty)
	o.ex,o.ey=ox,oy
	mktower(16)
end

function is_tile_safe(mx,my)
	local sp=mget(mx,my)
	return not fget(sp,0) and sp!=88
end

function find_safe_pos(k,px,py,ax,ay)
	local v,fx,bs=k<3,k%2==1 and 14 or 1,flr((k<3 and px or py)/8)
	for off=0,15 do for sg=-1,1,2 do
		local c=bs+off*sg
		if c>=1 and c<=14 then
			local tx,ty=v and c or fx,v and fx or c
			if (tx!=ax or ty!=ay) and is_tile_safe(16+tx,ty) then return tx*8,ty*8,tx,ty end
		end
	end end
	local fc=mid(1,bs,14)
	local tx,ty=v and fc or fx,v and fx or fc
	mset(16+tx,ty,29)
	return tx*8,ty*8,tx,ty
end

function update_transition()
	trans_off+=4
	for f in all(ftxt) do f.y-=0.4 f.t-=1 if f.t<0 then del(ftxt,f) end end
	local pr=min(trans_off/128,1)
	for q in all(ps) do
		if q.h>0 then q.x,q.y=q.sx+(q.ex-q.sx)*pr,q.sy+(q.ey-q.sy)*pr end
	end
	if trans_off>=128 then
		for y=0,15 do for x=0,15 do mset(x,y,mget(x+16,y)) end end
		if had_towers and #old_towers==0 then
			local q=ps[1]
			add_sc(3) add_ftxt(q.ex,q.ey-8,"clear!+"..fmt_pts(3),10) sfx"8"
		end
		for q in all(ps) do
			if q.h<=0 then
				q.h,q.inv,q.t=flr(q.max_h/2),true,45
				add_ftxt(q.ex,q.ey,"revive!",q.id==2 and 12 or 11)
			elseif q.h<q.max_h then
				q.h=min(q.h+1,q.max_h)
				add_ftxt(q.ex,q.ey,"+1 hp",q.id==2 and 12 or 11)
			end
			q.x,q.y,q.dx,q.dy,q.frate=q.ex,q.ey,0,0,0
		end
		clr_old()
		had_towers,ekilled,level,maxenemy=#towers>0,0,level+1,maxenemy+2
		state="game"
	end
end

function draw_transition()
	local o,k,ox,oy,nx,ny=trans_off,trans_dir,0,0,0,0
	if k==1 then oy,ny=o,o-128
	elseif k==2 then oy,ny=-o,128-o
	elseif k==3 then ox,nx=o,o-128
	else ox,nx=-o,128-o end
	apply_biome_pal(level) map(0,0,ox,oy,16,16) pal()
	apply_biome_pal(level+1) map(16,0,nx,ny,16,16) pal()
	local function dt(tb,ax,ay)
		for v in all(tb) do
			local z=v.sp==68 and 2 or 1
			spr(v.sp+(v.ta or 0),v.x+ax,v.y+ay,z,z)
		end
	end
	dt(old_towers,ox,oy) dt(old_drops,ox,oy) dt(towers,nx,ny)
	drplayers()
end

function fmt_pts(v) return v==0 and "0" or v.."00" end
function distance(x1,y1,x2,y2) local dx,dy=min(160,abs(x2-x1)),y2-y1 return sqrt(dx*dx+dy*dy) end
function hit(x,y,w,h)
	for i=x,x+w,w do
		if fget(mget(i/8,y/8),0) or fget(mget(i/8,(y+h)/8),0) then return true end
	end
end
function coll(a,b)
	local ao,bo=a.bx or 0,b.bx or 0
	local dx,dy=a.x+ao-b.x-bo,a.y+ao-b.y-bo
	return dx<=b.bw and -dx<=a.bw and dy<=b.bw and -dy<=a.bw
end

function musict()
	mon=not mon
	music(mon and 0 or -1,0,3)
	menuitem(1,mon and "music: on" or "music: off",musict)
end
__gfx__
0000000000000500000000000000000000000bbd00033d00db33d00000000000000000000000800000000000000000000000000000000000000000000000f000
0000000000000d00000000500000bbd005d5555b0db44b00b544b0000000000000000000000880000000000008004400070066000000660000060000fff000f0
0070070000000500000000d05d5555b00000b4430b544b00b544b000dbbbd000000000000008e000000000000de3440006076600060066000006600000000000
0007700000dbb50000000050000b04430000b4430b500b0005bbd0003440b000dbbd0000000e700088e7e880003300000077000000770000000000000000100f
0007700000b005b0000dbb50000b04430000dbbd005bbd00050000003440b000344b00000007e000088e7e880e33d0500077670000006000000600000000008f
0070070000b445b0000b445b000dbbbd00000000005000000d0000000b5555d5344b0000000e800000000000088ee500077000000070000000000000000ff000
0000000000b44bd0000b445b000000000000000000d00000050000000dbb0000b5555d500008800000000000808550807070000000000000000000000900f000
0000000000d33000000d33bd0000000000000000005000000000000000000000dbb00000000800000000000000580500005700000000000000000000f0000f00
000000ff000000008ff0000000000000fffff999999ffffff94555555555449f16666661ffffff9fffffafffffffffffafffffffffffffffaafffffffbfbfbbf
009008f000000000fff000000000f000ffff95444459fffff9455555d555549f61666616fffffffffffffffffffffffffafffffffffafffffaf39ffffbf3bbff
0000ff000000f00000001ff00000f800fff9445555449ffff99455555555499f66661666ffffffffffffff6ffffffffffffffaffffafffffaff33ffffbb3b33b
0000f000000b20900000fff0000ff000ff945555555549ffff944455555549ff6651d566fdffffffafff9f6ffffbfbffffafffaffaffaffaff3933ffff3b9bff
0ff200900000000000b9fff0000f2000ff945555555549ffff994455554499ff665dd566ffffffffaff94ffffff535ffffffffffaffff9fafff33ffffff499ff
00f0000000000f000990000f00fffff0f94555555555549ffff9954444599fff66655666ffffffffaff4ffffafff5fffffaffffffffffffffff33ffffff44fff
0ff0b0000fa00ff00000000000000ffff94555d55555449ffffff999999fffff61666616fffffffffffffffffffffff6faffffffffffffafff4444fffff44fff
0f000000000000ff000ff00800090f00f94555555555449fffffffffffffffff16666661fffffffffffffffffffffff6ffafffff6ffffffffffffffffff44fff
2222222200222200fff44fff16666661166666611666666116666661166666611666666116666661166666610000000000bbbb000006bb000000088888000000
27777772022aa2006ff44fff6166661661666616616666166166661661666616616666166166661661666616000000000bbbbbb000006bb00001888888810000
2778877202222200fff44fff6668866666658866666556666665566666655666666556666665566666885666000ee000bb6bb6bb766666bb0011888888811000
27888872022aa200fff44ffa665885666658886666558866665585666658856666585566668855666688856600e87800b66bb66bbbbbbbbb0011882228811000
2788887202222200fff44fff665885666655856666558866665888666658856666888566668855666658556600ee8800606bb606bbbbbbbb0011822222811000
27788772022aa200fff44fff666556666665566666655666666588666668866666885666666556666665566600088000006bb600766666bb0011822222811000
2777777202222200ff4444ff616666166166661661666616616666166166661661666616616666166166661600000000006bb60000006bb00011822222811000
2222222202222200f445544f166666611666666116666661166666611666666116666661166666611666666100000000007bb7000006bb000011882228811000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000011888288811000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000118dd2dd811000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000118d626d811000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000118dd2dd811000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001888288810000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002255255220000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000200000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000200000000
000008888800000000000000000000000000080888000000600000000dd1ddd1ffffffffddd1ddd0000000000885555555555588000000000000000000000005
000188555881000000000000000000000c018000088100000000600d1dd11111551155551dd11111000000008588888888888885800000000000000000000050
000188555881000000000000000000000000005050810c000d60d0001111555555555115111151dd000000088111111111111111880000000000011111111500
000188858881000000111000000111d0000100a00081000000060000d115511551151115555551dd000011188181181181181181881110000000000010105000
000088858880000000888822c88888d0000008a54000080000000000dd1551155115555551115111000011185181181181181181581110000000000088850000
000022252220000008888822ccddd850800000900e900000060d0d00dd155555555511115115551d000011188181181181181181881110002200000888588000
000022222220000008558822ccd6d8500000e99240a00080000006001115115511111dd15555151d001111188111111111111111881111102200008885cc8800
0000ccccccc0000008555552ccd6d8500000eac440040880d00d000d115555551ddd1ddd55555511001111185888888888888888581111102888888858cc8800
00008ccccc80000008558822ccd6d8500000a044ce04080000000000f511511d00000000d151115f001111155888888888888888551111102888888588cc8800
00008ddddd80000008888822ccddd85000000d0d0000000000000000f51151dd00000000d151155f000111188888888888888888881111102000005888cc8800
00018d666d81000000888822c88888d080000d600080000000000000f55551dd000000001155555f000111188882222222222288881111002000050888888000
00018ddddd81000000111000000111d008000d9dd001000000000000f111511100000000d115511f000111188882222222222288851111002000500088880000
00018888888100000000000000000000000000a90001000000000000f115551d00000000dd15511f000111158882222222222288881111000005000010010000
000dd55555dd00000000000000000000000d059050d0000000000000f555151d00000000dd15555f000111188882222222222288881111000050011111111100
00000000000000000000000000000000000000000000000000000000f555151d00000000d115115f000111182222222555222222281111000500000000000000
00000000000000000000000000000000000000000000000000000000f5555511000000001155555f000111182222225555522222281111005000000000000000
00000000000000005000222222200000000022222220000500000000d1511155ddd1ddd155555511000111152222225555522222251111005000000000000000
00000000000000000500000882200000000000088220005000000000d15115551dd111115511511d000111182222222555222222281111000500000000000000
000000000000000000500008800000000000000880000500000000001155555111115555555551dd000111188882222222222288881111000050011111111100
00111111111100000005000880000000000000088000500000000000d115115555555115511551dd000111188882222222222288851111000005000010100000
01111111111112000000500880000000000000088005000000000000dd155555511151155115511d000011158882222222222288881110000000500088880000
08888888888882000010050880000100001000088050010000000000dd1511115115555555551111000011188888882222288888881110002200050888888000
888822288ddd8500001000588800010000100088850001000000000011111dd15555115511111dd1000011188888882222288888851110002200005888cc8800
888222228d6d8500001008858880010000100888588001000000000001dd1dddffffffff1ddd1dd0000011158555552222255555881110002888888588cc8800
88822222222222220011888858881100001188858888110000000000000000000000000000000000000011188556662222266655881110002888888858cc8800
888222228d6d85000010888885880100001088588888010000000000000000000000000000000000000011188555552222255555881110002000008885cc8800
888822288ddd8500001088cccc581100001085cccc88110000000000000000000000000000000000000011158888882222288888851110002000000888588000
0888888888888200001188cccc850100001158cccc88010000000000000000000000000000000000000000088888882222288888880000002000000088850000
01111111111112000010088888805100001508888880010000000000000000000000000000000000000000088888882222288888880000000000000010015000
00111111111100000010008888000500005000888800010000000000000000000000000000000000000000008895552222255598800000000000011111111500
00000000000000000000000000000050050000000000000000000000000000000000000000000000000000000895552222255598000000000000000000000050
00000000000000000000000000000005500000000000000000000000000000000000000000000000000000000000002222200000000000000000000000000005
__label__
afffffffafffffffafffffffafffffffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffff
fafffffffafffffffafffffffafffffffffafffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffff
fffffafffffffafffffffafffffffaffffaffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaff
ffafffafffafffafffafffafffafffaffaffaffaffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffaf
ffffffffffffffffffffffffffffffffaffff9faffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
ffafffffffafffffffafffffffafffffffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffff
fafffffffafffffffafffffffaffffffffffffaffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffff
ffafffffffafffffffafffffffafffff6fffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffff
ffffffffffffffffffffffffafffffffafffffffafffffffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffff
fffafffffffafffffffafffffafffffffafffffffafffffffffafffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffff
ffafffffffafffffffaffffffffffafffffffafffffffaffffaffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaff
faffaffafaffaffafaffaffaffa0000000000000000000000aff0000000000000000000000aff0000000000000000000000fffafffafffafffafffafffafffaf
affff9faaffff9faaffff9fafff0aaaaaaaaaaaaaaaaaaaa00ff0aaaaaaaaaaaaaaaaaaaa00ff0aaaaaaaaaaaaaaaaaaaa00ffffffffffffffffffffffffffff
ffffffffffffffffffffffffffa0aaaaaaaaaaaaaaaaaaaa100f0aaaaaaaaaaaaaaaaaaaa100f0aaaaaaaaaaaaaaaaaaaa100fffffafffffffafffffffafffff
ffffffafffffffafffffffaffaf0aaaaaaaaaaaaaaaaaaaa110f0aaaaaaaaaaaaaaaaaaaa110f0aaaaaaaaaaaaaaaaaaaa110ffffafffffffafffffffaffffff
6fffffff6fffffff6fffffffffa0aaaaaaaaaaaaaaaaaaaa110f0aaaaaaaaaaaaaaaaaaaa110f0aaaaaaaaaaaaaaaaaaaa110fffffafffffffafffffffafffff
afffffffafffffffafffffffaff0aaaaaaaaaaaaaaaaaaaa110f0aaaaaaaaaaaaaaaaaaaa110f0aaaaaaaaaaaaaaaaaaaa110fffafffffffafffffffafffffff
fafffffffafffffffafffffffaf001111aaaaaaaaaa11111110f0aaaaa1111111111aaaaa110f0aaaaa1111111111aaaaa110ffffafffffffafffffffaffffff
fffffafffffffafffffffaffffff00111aaaaaaaaaa11111110f0aaaaa1111111111aaaaa110f0aaaaa1111111111aaaaa110ffffffffafffffffafffffffaff
ffafffafffafffafffafffafffaff0000aaaaaaaaaa11000000f0aaaaa1100000000aaaaa110f0aaaaa1100000000aaaaa110ffaffafffafffafffafffafffaf
ffffffffffffffffffffffffffffffff0aaaaaaaaaa110ffffff0aaaaa110ffffff0aaaaa110f0aaaaa110ffffff0aaaaa1109faffffffffffffffffffffffff
ffafffffffafffffffafffffffafffff0aaaaaaaaaa110ffffaf0aaaaa110fffffa0aaaaa110f0aaaaa1100000000aaaaa110fffffafffffffafffffffafffff
fafffffffafffffffafffffffaffffff0aaaaaaaaaa110fffaff0aaaaa110ffffaf0aaaaa110f0aaaaaaaaaaaaaaaaaaaa110faffafffffffafffffffaffffff
ffafffffffafffffffafffffffafffff0aaaaaaaaaa110ffffaf0aaaaa110fffffa0aaaaa110f0aaaaaaaaaaaaaaaaaaaa110fffffafffffffafffffffafffff
afffffffafffffffafffffffafffffff0aaaaaaaaaa110ffddd10aaaaa110fffaff0aaaaa110f0aaaaaaaaaaaaaaaaaaaa110999999fffffffffffffafffffff
fafffffffafffffffafffffffaffffff0aaaaaaaaaa110551dd10aaaaa110ffffaf0aaaaa110f0aaaaaaaaaaaaaaaaaaaa1105444459fffffffffffffaffffff
fffffafffffffafffffffafffffffaff0aaaaaaaaaa1101511110aaaaa110ffffff0aaaaa110f0aaaaaaaaaaaaaaaaaaaa11045555449ffffffffffffffffaff
ffafffafffafffafffafffafffafffaf0aaaaaaaaaa1101555550aaaaa110ffaffa0aaaaa110f0aaaaa111111111111111110555555549fffffbfbffffafffaf
ffffffffffffffffffffffffffffffff0aaaaaaaaaa1105551110aaaaa1109fafff0aaaaa110f0aaaaa111111111111111110555555549fffff535ffffffffff
ffafffffffafffffffafffffffafffff0aaaaaaaaaa1101151150aaaaa110fffffa0aaaaa110f0aaaaa1100000000000000005555555549fafff5fffffafffff
fafffffffafffffffafffffffaffffff0aaaaaaaaaa110d155550aaaaa110faffaf0aaaaa110f0aaaaa110fffff44ffff94555d55555449ffffffff6faffffff
ffafffffffafffffffafffffffafffff0aaaaaaaaaa110dd55550aaaaa1100000000aaaaa110f0aaaaa110fffff44ffff94555555555449ffffffff6ffafffff
afffffffafffffffafffffffafffffff0aaaaaaaaaa11061d1510aaaaaaaaaaaaaaaaaaaa110f0aaaaa110fffff44ffff94555555555449fafffffffafffffff
fafffffffafffffffafffffffaffffff0aaaaaaaaaa11016d1510aaaaaaaaaaaaaaaaaaaa110f0aaaaa110ff6ff44ffff9455555d555549ffafffffffaffffff
fffffafffffffafffffffafffffffaff0aaaaaaaaaa1106611550aaaaaaaaaaaaaaaaaaaa110f0aaaaa110fffff44ffff99455555555499ffffffafffffffaff
ffafffafffafffafffafffafffafffaf0aaaaaaaaaa11066d1150aaaaaaaaaaaaaaaaaaaa110f0aaaaa110affff44ffaff944455555549ffffafffafffafffaf
ffffffffffffffffffffffffffffffff0aaaaaaaaaa11066dd150aaaaaaaaaaaaaaaaaaaa110f0aaaaa110fffff44fffff994455554499ffffffffffffffffff
ffafffffffafffffffafffffffafffff0011111111111066dd15001111111111111111111110f001111110fffff44ffffff9954444599fffffafffffffafffff
fafffffffafffffffafffffffafffffff001111111111016d115100111111111111111111110ff00111110ffff4444fffffff999999ffffffafffffffaffffff
ffafffffffafffffffafffffffaffffff5000000000000611155550000000000000000000000fff0000000fff445544fffffffffffffffffffafffffffafffff
afffffffafffffffafffffffffffffffd1511155ddd1ddd155555511afffffffafffffffafffffffafffffffafffffffafffffffffffffffafffffffafffffff
fafffffffafffffffafffffffffaffffd15115551dd111115511511dfafffffffafffffffafffffffafffffffafffffffafffffffffafffffafffffffaffffff
fffffafffffffafffffffaffffafffff1155555111115555555551ddfffffafffffffafffffffafffffffafffffffafffffffaffffaffffffffffafffffffaff
ffafffafffafffafffafffaffaffaffad115115555555115511551ddffafffafffafffafffafffafffafffafffafffafffafffaffaffaffaffafffafffafffaf
ffffffffffffffffffffffffaffff9fadd155555511151155115511dffffffffffffffffffffffffffffffffffffffffffffffffaffff9faffffffffffffffff
ffaff00000000000000fff00000ffff000001110000000000000011100000000000000fff00000000000000fff00000000000000fff00000000000000fafffff
fafff0aaaaaaaaaaaa00ff0aaa00ffa0aaa00dd0aaaaaaaaaaaa00d10aaaaaaaaaaaa00ff0aaaaaaaaaaaa00fa0aaaaaaaaaaaa00ff0aaaaaaaaaaaa00ffffff
ffaff0aaaaaaaaaaaa100f0aaa100ff0aaa100d0aaaaaaaaaaaa100f0aaaaaaaaaaaa100f0aaaaaaaaaaaa100f0aaaaaaaaaaaa100f0aaaaaaaaaaaa100fffff
affff0aaaaaaaaaaaa110f0aaa110ff0aaa110f0aaaaaaaaaaaa110f0aaaaaaaaaaaa110f0aaaaaaaaaaaa110f0aaaaaaaaaaaa110f0aaaaaaaaaaaa110fffff
fafff0aaa111111111110f0aaa110ff0aaa110f0aaa111111aaa110f0aaa111111aaa110f0011aaaaaa111110a0aaa111111111110f0aaa111111aaa110fffff
fffff0aaa111111111110a0aaa110af0aaa110f0aaa111111aaa110f0aaa111111aaa110ff001aaaaaa111110f0aaa111111111110a0aaa111111aaa110ffaff
ffaff0aaa110000000000f0aaa110000aaa110f0aaa110000aaa110f0aaa110000aaa110faf00aaaaaa110000f0aaa110000000000f0aaa110000aaa110fffaf
fffff0aaaaaaaaaaaa00ff0aaaaaaaaaaaa110f0aaa110ff0aaa110f0aaa110ff0aaa110afff0aaaaaa110ffff0aaaaaaaaa00ffaff0aaaaaaaaa011110fffff
ffaff0aaaaaaaaaaaa100f0aaaaaaaaaaaa110f0aaa110ff0aaa110f0aaa110ff0aaa110ffff0aaaaaa110ffff0aaaaaaaaa100ffff0aaaaaaaaa101110fffff
fafff0aaaaaaaaaaaa110f0aaaaaaaaaaaa110a0aaa110ff0aaa110f0aaa110ff0aaa110ffff0aaaaaa110fffa0aaaaaaaaa110ffff0aaaaaaaaa110000fffff
ffaff0011111111aaa110f0aaa111111aaa110f0aaa110ff0aaa110f0aaa110ff0aaa1106fff0aaaaaa110ffff0aaa111111110f6ff0aaa111aaa110ffafffff
ffffff001111111aaa110f0aaa111111aaa110f0aaa110ff0aaa110f0aaa110fa0aaa110afff0aaaaaa110ffaf0aaa111111110faff0aaa111aaa110ffffffff
fffaf0000000000aaa110f0aaa110000aaa110f0aaa110000aaa110f0aaa110000aaa110faff0aaaaaa110fffa0aaa1100000000faf0aaa110aaa1100ffaffff
ffaff0aaaaaaaaaaaa110a0aaa110af0aaa110f0aaaaaaaaaaaa110f0aaaaaaaaaaaa110ffff0aaaaaa110ffff0aaaaaaaaaaaa00ff0aaa110011aaa00afffff
faffa0aaaaaaaaaaaa110f0aaa110fa0aaa110a0aaaaaaaaaaaa110f0aaaaaaaaaaaa110ffaf0aaaaaa110afff0aaaaaaaaaaaa100a0aaa110001aaa100faffa
affff0aaaaaaaaaaaa110f0aaa110ff0aaa110f0aaaaaaaaaaaa110f0aaaaaaaaaaaa110ffff0aaaaaa110ffff0aaaaaaaaaaaa110f0aaa110f00aaa110ff9fa
fffff0011111111111110f0011110ff0011110f0011111111111110f0011111111111110ffaf0011111110ffff0011111111111110a0011110ff0011110fffff
ffffff001111111111110ff001110fff001110ff001111111111110ff001111111111110fafff001111110fffaf001111111111110ff001110fff001110fffaf
6ffffff00000000000000fff00000ffff00000ff600000000000000fff00000000000000ffafff00000000ffffaf00000000000000aff00000ffff00000fffff
afffffffafffffffafffffffafffffffafffffffafffffffffffffffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffff
fafffffffafffffffafffffffafffffffafffffffafffffffffafffffffafffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffff
fffffafffffffafffffffafffffffafffffffafffffffaffffafffffffaffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaff
ffafffafffafffafffafffafffafffafffafffafffafffaffaffaffafaffaffaffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffaf
ffffffffffffffffffffffffffffffffffffffffffffffffaffff9faaffff9faffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
ffafffffffafffffffafffffffafffffffafffffffafffffffffffffffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffff
fafffffffafffffffafffffffafffffffafffffffaffffffffffffafffffffaffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffff
ffafffffffafffffffafffffffafffffffafffffffafffff6fffffff6fffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffff
afffffffafffffffffffffffafffffffafffffffffffafffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffff
fafffffffafffffffffffffffafffffffafffffffffffffffffafffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffff
fffffafffffffafffffffffffffffafffffffaffffffff6fffaffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaff
ffafffafffafffaffffbfbffffafffafffafffafafff9f6ffaffaffaffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffaf
fffffffffffffffffff535ffffffff555555555555555555555555555555555555555555555555555555555555555555555fffffffffffffffffffffffffffff
ffafffffffafffffafff5fffffaff51111111111111111111111111111111111111111111111111111111111111111111115ffffffafffffffafffffffafffff
fafffffffafffffffffffff6faff5117771777177711771177111111777771111117771177111111771777177717771777115ffffafffffffafffffffaffffff
ffafffffffaffffffffffff6ffaf51171717171711171117111111177111771111117117171111171111711717171711711150ffffafffffffafffffffafffff
afffffffafffffffafffffffafff51177717711771177717771111177171771111117117171111177711711777177111711150ffafffffffafffffffafffffff
fafffffffafffffffafffffffaff51171117171711111711171111177111771111117117171111111711711717171711711150fffafffffffafffffffaffffff
fffffafffffffafffffffaffffff51171117171777177117711111117777711111117117711111177111711717171711711150fffffffafffffffafffffffaff
ffafffafffafffafffafffafffaff5111111111111111111111111111111111111111111111111111111111111111111111500faffafffafffafffafffafffaf
ffffffffffffffffffffffffffffff555555555555555555555555555555555555555555555555555555555555555555555009faffffffffffffffffffffffff
ffafffffffafffffffafffffffaffff000000000000000000000000000000000000000000000000000000000000000000000ffffffafffffffafffffffafffff
fafffffffafffffffafffffffaffffffffffffafffffffaffafffffffafffffffafffffffafffffffafffffffaffffffffffffaffafffffffafffffffaffffff
ffafffffffafffffffafffffffafffff6fffffff6fffffffffafffffffafffffffafffffffafffffffafffffffafffff6fffffffffafffffffafffffffafffff
afffffffafffffffafffffffaf555555555555555555555555555555555555555555555555555555555555555555555555555559999fffffffffffffafffffff
fafffffffafffffffafffffff51111111111111111111111111111111111111111111111111111111111111111111111111111154459fffffffffffffaffffff
fffffafffffffafffffffaff5111117777711111117717171177117717771111117777711111117717771777177717771777111155449ffffffffffffffffaff
ffafffafffafffafffafffaf51111771717711111711171717171717117111111771117711111711117117171717171117111111505549fffffbfbffffafffaf
ffffffffffffffffffffffff51111777177711111777177717171717117111111771717711111777117117711777177117711111505549fffff535ffffffffff
ffafffffffafffffffafffff511117717177111111171717171717171171111117711177111111171171171717171711171111115055549fafff5fffffafffff
fafffffffafffffffaffffff511111777771111117711717177117711171111111777771111117711171171717171711177711115055449ffffffff6faffffff
ffafffffffafffffffaffffff51111111111111111111111111111111111111111111111111111111111111111111111111111150055449ffffffff6ffafffff
afffffffffffffffffffffffff5555555555555555555555555555555555555555555555555555555555555555555555555555500555449fafffffffafffffff
fafffffffffafffffffafffffff00000000000000000000000000000000000000000000000000000000000000000000000000000d555549ffafffffffaffffff
fffffaffffafffffffaffffffff9445555449ffffffffafffffffffffffffafffffffafffffffafffffffafffff44ffff99455555555499ffffffafffffffaff
ffafffaffaffaffafaffaffaff945555555549ffffafffaffffbfbffffafffafffafffafffafffafffafffaffff44ffaff944455555549ffffafffafffafffaf
ffffffffaffff9faaffff9faff945555555549fffffffff55555555555555555555555555555555555fffffffff44fffff994455554499ffffffffffffffffff
ffaffffffffffffffffffffff94555555555549fffafff5111111111111111111111111111111111115ffffffff44ffffff9954444599fffffafffffffafffff
faffffffffffffafffffffaff94555d55555449ffafff51a1a1aaa11111aaa1aaa1a111aaa1aaa1aaa15ffffff4444fffffff999999ffffffafffffffaffffff
ffafffff6fffffff6ffffffff94555555555449fffaff51a1a11a111a1111a1a1a1a11111a1a1a1a1a150ffff445544fffffffffffffffffffafffffffafffff
afffffffaffffffffffffffff94555555555449faffff51aaa11a111111aaa1aaa1aaa111a1a1a1a1a150fffafffffffafffffffffffffffafffffffafffffff
fafffffffafffffffffafffff9455555d555549ffafff51a1a11a111a11a111a1a1a1a111a1a1a1a1a150ffffafffffffafffffffffafffffafffffffaffffff
fffffafffffffaffffaffffff99455555555499ffffff51a1a1aaa11111aaa1aaa1aaa111a1aaa1aaa150afffffffafffffffaffffaffffffffffafffffffaff
ffafffafffafffaffaffaffaff944455555549ffffafff511111111111111111111111111111111111500fafffafffafffafffaffaffaffaffafffafffafffaf
ffffffffffffffffaffff9faff994455554499fffffffff5555555555555555555555555555555555500ffffffffffffffffffffaffff9faffffffffffffffff
ffafffffffaffffffffffffffff9954444599fffffafffff00000000000000000000000000000000000fffffffafffffffafffffffffffffffafffffffafffff
fafffffffaffffffffffffaffffff999999ffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffffffffffaffafffffffaffffff
ffafffffffafffff6fffffffffffffffffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffff6fffffffffafffffffafffff
afffffffffffffffffffffffaffffffffbfbfbbfafffffffafffffffafffffffafffffffffffffffaaffffffafffffffafffffffffffffffffffffffafffffff
fafffffffffafffffffafffffafffffffbf3bbfffafffffffafffffffafffffffafffffffffafffffaf39ffffafffffffafffffffffafffffffafffffaffffff
fffffaffffafffffffaffffffffffafffbb3b33bfffffafffffffafffffffafffffffaffffafffffaff33ffffffffafffffffaffffafffffffaffffffffffaff
ffafffaffaffaffafaffaffaffafffafff3b9bffffafffafffafffafffafffafffafffaffaffaffaff3933ffffafffafffafffaffaffaffafaffaffaffafffaf
ffffffffaffff9faaffff9fafffffffffff499ffffffffffffffffffffffffffffffffffaffff9fafff33fffffffffffffffffffaffff9faaffff9faffffffff
ffafffffffffffffffffffffffaffffffff44fffffafffffffafffffffafffffffaffffffffffffffff33fffffafffffffafffffffffffffffffffffffafffff
faffffffffffffafffffffaffafffffffff44ffffafffffffafffffffafffffffaffffffffffffafff4444fffafffffffaffffffffffffafffffffaffaffffff
ffafffff6fffffff6fffffffffaffffffff44fffffafffffffafffffffafffffffafffff6fffffffffffffffffafffffffafffff6fffffff6fffffffffafffff
afffffffffffffffafffffffaffffffffff44fffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffffffffffffffff
fafffffffffafffffafffffffaffffff6ff44ffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffafffffffaffff
fffffaffffaffffffffffafffffffafffff44ffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffafffffffafffff
ffafffaffaffaffaffafffafffafffaffff44ffaffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffaffaffaffafaffaffa
ffffffffaffff9fafffffffffffffffffff44fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffaffff9faaffff9fa
ffafffffffffffffffafffffffaffffffff44fffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffffffffffffff
faffffffffffffaffafffffffaffffffff4444fffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffffffffffafffffffaf
ffafffff6fffffffffafffffffaffffff445544fffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffff6fffffff6fffffff

__gff__
0000000000000000000000000000000000000000010101010001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000010001000000000000000000000000000000000000000000000000000000000001000100000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
19020000220001a0511701113021100310e0410b0410a051070510406102061020710000000501005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500
01020000106101a610126000c60000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
100500003f0163a016360162a0163b010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
c80400002d636286162461622616206161b616196161661614616116160e6160e6160000500004000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
4604000016007100070c0720907205072040720307202072010720007200702007020070200702007020070200702007020070200702007020070200702007020070200702007020070200702007020070200702
110f00001e050000001e0501d0501b0501a0601a0621a062000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0105000011574160741357418074155641a064165641b064185641d0541a7541f5541b054217541d544220441f744245342103426734220342772424024297140070400704007040070400704007040070400704
000100002d62000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
090d0000200001b030200001b0301d0201e0302003020040200401b0001d7001b0001d0001e0002000020000200001b7001b7001c7001c7000000000000000000000000000000000000000000000000000000000
570b00001c7501c7501c7501c750000000000000000000001c7501c7501c7501c750000000000000000000001c7501c7501c7501c750000000000000000000001c7501c7501c7501c75000000000000000000000
0104000014173007000c1000000000000000001417300700000000000000000000001417300700000000000000000000001417300700000000000000000000001417300700000000000000000000001417300700
0005000011574160741357418074155641a064165641b064185641d0541a7541f5541b054217541d544220441f744245342103426734220342772424024297140070400704007040070400704007040070400704
940400003b6702b6403b67021620376702867031670266502c6502a650276502565022650206501d6501b6501965017640166401464012640106400d6400c6300a63008620076200562004620026200162000620
011c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
8f2100000c25502255022550e2550e2550225502255022550525505255052550a255092550925509255092550c25502255022550e2550e2550225502255022550525505255052550a25509255092550925509255
d72100000c25502255022550e2550e2550225502255022550525505255052550a2550925509255092550b2520c25502255022550e2550e2550225502255022550525505255052550a2550925509255092550b252
012100000007300073246250007300073000002462500000000730007324625000730007300000246250000000073000732462500073000730000024625000000007300073246250007300073000002462500000
012100000007300073246250007300073000002462500000000730007324625000730007300000246250000000073000732462500073000730000024625000002462524625246252462524625246252462524625
0d2100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0d2100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0d2100000510305103051030000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__music__
01 10124344
00 11124344
02 10134344

