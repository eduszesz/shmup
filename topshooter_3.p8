--topshooter
--by eduszesz

function _init()
	t=0
	map_w=128
	map_h=128
	dirs=split("up,down,left,right")
	cartdata("eduszesz_topshooter_v2")
	hiscore=dget(0)
	initialize()
end

function _update()
	t+=1

	if state=="start" then
		if btnp(🅾️) then
			state="game"
		end
	end

	if state=="game" or state=="level" then
		update_game()
	end

	if state=="transition" then
		update_transition()
	end

	if state=="over" then
		if btnp(🅾️) then
			state="start"
			initialize()
		end
	end
end

function _draw()
	cls(get_biome_bg(level))

	local sx,sy=0,0
	if shake>0 then
		sx=rnd(shake*2)-shake
		sy=rnd(shake*2)-shake
	end

	if state=="transition" then
		camera(sx,sy)
		draw_transition()
		camera()
		drhud()
		drftxt()
		return
	end

	camera(sx,sy)
	apply_biome_pal(level)
	map(0,0,0,0,16,16)
	pal()

	if state=="game" then
		draw_game()
	end

	if state=="level" then
		draw_game()
		draw_exit_arrow()
	end

	camera()

	if state=="game" or state=="level" then
		drhud()
		drftxt()
	end

	if state=="start" then
		local ly=6+flr(sin(t/90)+0.5)
		drlogo(34,ly)
		drbar(28,76,73,9)
		print("press 🅾️ to start",31,78,7)
		drbar(24,88,81,9)
		print("❎ shoot  🅾️ strafe",27,90,7)
		if hiscore>0 then
			local hs="hi:"..fmt_pts(hiscore)
			local hw=#hs*4+3
			local hx=64-flr(hw/2)
			drbar(hx,100,hw,9)
			print(hs,hx+2,102,10)
		end
	end

	if state=="over" then
		local s1="score:"..fmt_pts(score).."  lv:"..level
		local s2="hi:"..fmt_pts(hiscore)
		local bw=max(93,max(#s1,#s2)*4+5)
		local bx=64-flr(bw/2)
		drbar(bx,50,bw,27)
		print(s1,64-flr((#s1*4-1)/2),53,10)
		print(s2,64-flr((#s2*4-1)/2),61,7)
		print("press 🅾️ to play again",21,69,7)
	end
end

function drlogo(x,y)
	-- sprites 96,97,112,113 (0,48,16x16) em escala 4x
	-- opcional para destacar na areia: pal(5,10) pal(1,4) ou pal(5,7)
	for i=1,15 do pal(i,0) end
	for o in all({{-1,0},{1,0},{0,-1},{0,1},{1,1}}) do
		sspr(0,48,16,16,x+o[1],y+o[2],64,64)
	end
	pal()
	sspr(0,48,16,16,x,y,64,64)
end

function initialize()
	frate,state,level,maxenemy,ekilled,score,combo,combo_t,shake,pwr_t,pwr_lvl=0,"start",1,10,0,0,1,0,0,0,0
	boss,boss_spawned,boss_warn=nil,false,0
	exit_dir,trans_dir,trans_off,trans_spd="up","up",0,4
	p_start_x,p_start_y,p_end_x,p_end_y=64,64,64,64
	p={x=64,y=64,sp=1,dx=0,dy=0,h=10,max_h=10,t=15,t0=15,inv=false,tsk="walk",id="player",dirx=false,diry=false,box={x1=1,y1=1,x2=6,y2=6}}
	bullets,smoke,enemies,explosions,sparks,corpses,dust,fumes,towers,drops,ftxt,old_towers,old_corpses,old_drops={},{},{},{},{},{},{},{},{},{},{},{},{},{}
	mkmap(0,0,0)
	corrmap(0,0)
	mktower(0,0)
	had_towers=#towers>0
	if not is_tile_safe(flr(p.x/8),flr(p.y/8)) then
		mset(flr(p.x/8),flr(p.y/8),29)
	end
end

function get_biome_idx(lv)
	return flr((lv-1)/2)%4
end

function is_boss_level()
	return level%2==0
end

function get_boss_type()
	return (flr(level/2)%2==1) and "tank" or "heli"
end

function get_biome_bg(lv)
	local b=get_biome_idx(lv)
	if b==1 then return 9 end
	if b==2 then return 1 end
	if b==3 then return 6 end
	return 15
end

function apply_biome_pal(lv)
	local b=get_biome_idx(lv)
	if b==1 then
		-- entardecer / canion (dunas ocre)
		pal(15,9)
		pal(10,15)
		pal(9,4)
		pal(4,2)
		pal(13,5)
		pal(1,0)
	elseif b==2 then
		-- noite no deserto
		pal(15,1)
		pal(10,13)
		pal(9,5)
		pal(13,5)
	elseif b==3 then
		-- salar / deserto de sal
		pal(15,6)
		pal(6,13)
		pal(10,7)
		pal(9,4)
		pal(1,0)
	end
end

function drbar(x,y,w,h)
	rrectfill(x+1,y+1,w,h,2,0)
	rrectfill(x,y,w,h,2,1)
	rrect(x,y,w,h,2,5)
end

function print_sh(txt,x,y,c)
	for d=-1,1,2 do
		print(txt,x+d,y,0)
		print(txt,x,y+d,0)
	end
	print(txt,x,y,c)
end

function spr_out(s,x,y,w,h,fx,fy,oc)
	for i=1,15 do pal(i,oc) end
	for d=-1,1,2 do
		spr(s,x+d,y,w,h,fx,fy)
		spr(s,x,y+d,w,h,fx,fy)
	end
	pal()
end

function update_game()
	if shake>0 then shake=max(0,shake-0.5) end
	if combo_t>0 then
		combo_t-=1
		if combo_t==0 then combo=1 end
	end
	if pwr_t>0 then
		pwr_t-=1
		if pwr_t==0 then pwr_lvl=0 end
	end
	for e in all(enemies) do
		if e.flash>0 then e.flash-=1 end
	end
	upplayer()
	if state=="transition" then return end
	updbullets()
	updsmoke()
	upenemies()
	upexplosions()
	upsparks()
	upcorpses()
	updust()
	upfumes()
	uptowers()
	updrops()
	upftxt()
end

function draw_game()
	drcorpses()
	drdust()
	drdrops()
	drheli_shadows()
	drenemies(false)
	drtowers()
	drfumes()
	drplayer()
	drenemies(true)
	drbullets()
	drsparks()
	drsmoke()
	drexplosions()
end

function upplayer()
	invencible(p)
	p.dx,p.dy=0,0
	if btn(⬆️) then
		p.dy=-1
		if not btn(🅾️) then p.sp=1 end
	end
	if btn(⬇️) then
		p.dy=1
		if not btn(🅾️) then p.sp=5 end
	end
	if btn(⬅️) then
		p.dx=-1
		if not btn(🅾️) then p.sp=3 end
	end
	if btn(➡️) then
		p.dx=1
		if not btn(🅾️) then p.sp=7 end
	end

	local cd=3
	if pwr_lvl==1 then cd=1 end
	if pwr_lvl>=2 then cd=2 end
	if btn(❎) and frate<=0 and p.h>0 then
		fire(p)
		frate=cd
	end
	if frate>0 then frate-=1 end

	-- desliza na parede em vez de quicar (hitbox 1..6)
	if hit(p.x+p.dx+1,p.y+1,5,5,0) then p.dx=0 end
	if hit(p.x+1,p.y+p.dy+1,5,5,0) then p.dy=0 end

	for b in all(bullets) do
		if coll(p,b) and b.id=="enemy" and p.h>0 then
			del(bullets,b)
			if not p.inv then
				p.inv=true
				p.t=p.t0
				p.h-=1
				shake=max(shake,2.5)
				for i=1,rnd(5)+5 do mksparks(p) end
				if p.h<1 then
					shake=max(shake,4)
					mkexplosions(p)
					mkcorpses(p.x,p.y,p)
					p.x,p.y=-500,-500
				end
			end
		end
	end

	-- empurrao de inimigos terrestres checando parede
	if p.h>0 then
		for e in all(enemies) do
			if e.typ!="heli" and coll(p,e) then
				local kx=(p.x-e.x>0) and 2 or -2
				local ky=(p.y-e.y>0) and 2 or -2
				if not hit(p.x+kx+1,p.y+1,5,5,0) then p.x+=kx end
				if not hit(p.x+1,p.y+ky+1,5,5,0) then p.y+=ky end
			end
		end
	end

	if p.h>0 then
		p.x=mid(0,p.x+p.dx,map_w-8)
		p.y=mid(0,p.y+p.dy,map_h-8)

		if state=="level" then
			if (exit_dir=="up" and p.y<=0 and btn(⬆️))
			or (exit_dir=="down" and p.y>=map_h-8 and btn(⬇️))
			or (exit_dir=="left" and p.x<=0 and btn(⬅️))
			or (exit_dir=="right" and p.x>=map_w-8 and btn(➡️)) then
				start_transition(exit_dir)
			end
		end
	end
end

function drplayer()
	if p.h>0 then
		aniwalk(p,false,p.inv and t%4<2)
	end
end

function updbullets()
	for b in all(bullets) do
		local nx,ny=b.x+b.dx,b.y+b.dy
		local far=abs(b.x-b.ix)>10 or abs(b.y-b.iy)>10
		if far and (hit(nx+2,b.y+2,2,2,0) or hit(b.x+2,ny+2,2,2,0)) then
			mksparks(b)
			del(bullets,b)
		else
			b.x,b.y=nx,ny
			if b.x<-8 or b.x>128 or b.y<-8 or b.y>128 then
				del(bullets,b)
			end
		end
	end
end

function updsmoke()
	for s in all(smoke) do
		s.r-=1
		if s.r<0 then del(smoke,s) end
	end
end

function drbullets()
	for b in all(bullets) do
		if b.big then
			local cx,cy=b.x+4,b.y+4
			circfill(cx,cy,3,0)
			circfill(cx,cy,2,(t%4<2) and 10 or 8)
			pset(cx,cy,7)
		else
			spr_out(b.sp,b.x,b.y,1,1,false,false,0)
			if b.pwr then
				pal(8,10)
				pal(14,9)
			end
			spr(b.sp,b.x,b.y)
			pal()
		end
	end
end

function drsmoke()
	for s in all(smoke) do
		circfill(s.x,s.y,s.r,7)
	end
end

function spawn_bullet(p,ox,oy,dx,dy,sp,ispwr,spd,isbig)
	local v=spd or 6
	add(bullets,{x=p.x+ox,y=p.y+oy,sp=sp,dx=dx*v,dy=dy*v,ix=p.x+ox,iy=p.y+oy,id=p.id,pwr=ispwr,big=isbig,typ="bull",box={x1=2,y1=2,x2=6,y2=6}})
end

function fire(p,tg)
	local dx,dy,ox,oy,sox,soy,sp=0,-1,2,-4,5,0,9
	if p.sp==5 or p.sp==6 then
		dx,dy,ox,oy,sox,soy=0,1,-2,4,2,8
	elseif p.sp==3 or p.sp==4 then
		dx,dy,ox,oy,sox,soy,sp=-1,0,-2,-2,0,2,10
	elseif p.sp==7 or p.sp==8 then
		dx,dy,ox,oy,sox,soy,sp=1,0,2,1,8,5,10
	elseif p.sp==64 then
		if p.diry then
			dx,dy,ox,oy,sox,soy=0,-1,4,2,7,7
		else
			dx,dy,ox,oy,sox,soy=0,1,3,6,7,7
		end
	elseif p.sp==66 then
		if p.dirx then
			dx,dy,ox,oy,sox,soy,sp=-1,0,0,3,6,7,10
		else
			dx,dy,ox,oy,sox,soy,sp=1,0,7,4,9,7,10
		end
	elseif p.sp>=35 and p.sp<=42 then
		local vx,vy=tg.x-p.x,tg.y-p.y
		local mod=sqrt(vx*vx+vy*vy)
		if mod==0 then mod=1 end
		dx,dy,ox,oy,sox,soy,sp=vx/mod,vy/mod,3,3,3,3,43
	end

	local ispwr=(p.id=="player" and pwr_lvl>0)
	spawn_bullet(p,ox,oy,dx,dy,sp,ispwr)
	if p.id=="player" and pwr_lvl>=2 then
		-- tiro triplo em leque (~18 graus, modulo ~1.0)
		spawn_bullet(p,ox,oy,dx*0.95-dy*0.32,dy*0.95+dx*0.32,sp,true)
		spawn_bullet(p,ox,oy,dx*0.95+dy*0.32,dy*0.95-dx*0.32,sp,true)
	end
	mksmoke(sox,soy,p)
end

function mksmoke(ox,oy,p)
	add(smoke,{r=3,x=p.x+ox,y=p.y+oy})
end

function mktower(ox,oy)
	ox,oy=ox or 0,oy or 0
	local th=6+flr(level/2)
	for y=0,15 do
		for x=0,15 do
			if mget(ox+x,oy+y)==88 then
				add(towers,{x=x*8,y=y*8,sp=35,h=th,ta=0,flash=0,id="enemy",typ="tower",box={x1=0,y1=0,x2=7,y2=7}})
				mset(ox+x,oy+y,24)
			end
		end
	end
end

function uptowers()
	local rate=max(35,62-level*3)
	for tw in all(towers) do
		if tw.flash>0 then tw.flash-=1 end
		if t%rate==0 and p.h>0 and distance(tw.x,tw.y,p.x,p.y)<52 then
			fire(tw,p)
		end
		for b in all(bullets) do
			if coll(b,tw) and b.id=="player" then
				del(bullets,b)
				tw.flash=3
				tw.h-=1
				for i=1,rnd(5)+5 do mksparks(tw) end
				if tw.h<=0 then
					mkexplosions(tw)
					on_kill(tw,3,true)
					if state=="game" then ekilled+=1 end
					del(towers,tw)
					break
				end
			end
		end
		if t%5==0 then tw.ta=(tw.ta+1)%8 end
	end
end

function drtowers()
	for tw in all(towers) do
		if tw.flash>0 and t%2==0 then
			for i=1,15 do pal(i,7) end
			spr(tw.sp+tw.ta,tw.x,tw.y)
		else
			spr_out(tw.sp+tw.ta,tw.x,tw.y,1,1,false,false,0)
			spr(tw.sp+tw.ta,tw.x,tw.y)
		end
		pal()
	end
end

function mkenemies()
	local pi=rnd(dirs)
	local is_jipe=rnd()<min(0.25+level*0.07,0.6)
	local typ=is_jipe and "jipe" or "sdr"
	local sz=is_jipe and 2 or 1
	local x,y,dx,dy,sp,dirx,diry=rnd(104)+8,rnd(104)+8,0,0,1,false,false
	local off=is_jipe and 16 or 10

	if pi=="up" then
		y,dy,sp=-off,1,is_jipe and 64 or 5
	elseif pi=="down" then
		y,dy,sp,diry=130,-1,is_jipe and 64 or 1,is_jipe
	elseif pi=="left" then
		x,dx,sp=-off,1,is_jipe and 66 or 7
	else
		x,dx,sp,dirx=130,-1,is_jipe and 66 or 3,is_jipe
	end

	local eh=is_jipe and (4+flr((level-1)/2)) or (2+flr((level-1)/3))
	add(enemies,{sp=sp,x=x,y=y,dx=dx,dy=dy,h=eh,ft=60,flash=0,tsk="walk",id="enemy",typ=typ,dirx=dirx,diry=diry,box={x1=0,y1=0,x2=7*sz,y2=7*sz}})
end

function is_area_safe(tx,ty)
	for dy=0,1 do
		for dx=0,1 do
			if not is_tile_safe(tx+dx,ty+dy) then return false end
		end
	end
	return true
end

function find_tank_entry()
	local cands={}
	for s in all(dirs) do
		for pos=2,12 do
			local tx,ty=pos,1
			if s=="down" then ty=13
			elseif s=="left" then tx,ty=1,pos
			elseif s=="right" then tx,ty=13,pos end
			if is_area_safe(tx,ty) and distance(tx*8,ty*8,p.x,p.y)>32 then
				add(cands,{s,tx*8,ty*8})
			end
		end
	end
	if #cands>0 then
		local c=rnd(cands)
		return c[1],c[2],c[3]
	end
	for dy=0,2 do mset(7,dy,29) mset(8,dy,29) end
	return "up",56,8
end

function mkboss(typ)
	local b={typ=typ,id="enemy",boss=true,tsk="walk",ft=45,phase_t=40,burst=0,burst_t=0,atk=0,flash=0,dirx=false,diry=false,entering=true,box={x1=1,y1=1,x2=14,y2=14}}
	if typ=="tank" then
		local side,ex,ey=find_tank_entry()
		b.h=18+level*4
		b.max_h,b.tx,b.ty=b.h,ex,ey
		if side=="up" then b.x,b.y,b.dx,b.dy,b.sp=ex,-16,0,0.5,74
		elseif side=="down" then b.x,b.y,b.dx,b.dy,b.sp,b.diry=ex,128,0,-0.5,74,true
		elseif side=="left" then b.x,b.y,b.dx,b.dy,b.sp=-16,ey,0.5,0,76
		else b.x,b.y,b.dx,b.dy,b.sp,b.dirx=128,ey,-0.5,0,76,true end
	else
		local side=rnd(dirs)
		b.h=22+level*4
		b.max_h,b.ang,b.tx,b.ty,b.dx,b.dy=b.h,rnd(1),56,32,0,0
		if side=="up" then b.x,b.y,b.sp=56,-20,106
		elseif side=="down" then b.x,b.y,b.sp,b.diry=56,132,106,true
		elseif side=="left" then b.x,b.y,b.sp=-20,56,78
		else b.x,b.y,b.sp,b.dirx=132,56,78,true end
	end
	boss=b
	add(enemies,b)
	shake=max(shake,3)
end

function set_tank_dir(e,dx,dy,spd)
	e.dx,e.dy=dx*spd,dy*spd
	if dy>0 then e.sp,e.dirx,e.diry=74,false,false end
	if dy<0 then e.sp,e.dirx,e.diry=74,false,true end
	if dx>0 then e.sp,e.dirx,e.diry=76,false,false end
	if dx<0 then e.sp,e.dirx,e.diry=76,true,false end
end

function tank_blocked(x,y)
	return x<2 or x>110 or y<2 or y>110 or hit_area(x+1,y+1,13,13,0)
end

function try_tank_dir(e,dx,dy,spd)
	set_tank_dir(e,dx,dy,spd)
	return not tank_blocked(e.x+e.dx,e.y+e.dy)
end

function fire_tank(e,enraged)
	local dx,dy,ox,oy,sox,soy=0,1,4,12,7,16
	if e.sp==74 and e.diry then
		dx,dy,ox,oy,sox,soy=0,-1,4,-3,7,0
	elseif e.sp==76 then
		if e.dirx then dx,dy,ox,oy,sox,soy=-1,0,-3,4,0,8
		else dx,dy,ox,oy,sox,soy=1,0,12,4,16,8 end
	end
	local spd=enraged and 4.1 or 3.4
	local k=enraged and 0.28 or 0.34
	local c=enraged and 0.96 or 0.94
	spawn_bullet(e,ox,oy,dx,dy,43,false,spd,true)
	spawn_bullet(e,ox,oy,dx*c-dy*k,dy*c+dx*k,43,false,spd-0.3,true)
	spawn_bullet(e,ox,oy,dx*c+dy*k,dy*c-dx*k,43,false,spd-0.3,true)
	mksmoke(sox,soy,e)
	shake=max(shake,1.5)
end

function update_tank(e)
	local enraged=e.h<e.max_h*0.5
	local spd=enraged and 0.65 or 0.5
	if enraged and t%6==0 then mkfumes(e) end

	if e.entering then
		e.x+=e.dx
		e.y+=e.dy
		if t%4==0 then mkdust(e) end
		if (e.dx>0 and e.x>=e.tx) or (e.dx<0 and e.x<=e.tx)
		or (e.dy>0 and e.y>=e.ty) or (e.dy<0 and e.y<=e.ty) then
			e.x,e.y,e.entering=e.tx,e.ty,false
		end
		return
	end

	e.ft-=1
	local nx,ny=e.x+e.dx,e.y+e.dy
	local blocked=tank_blocked(nx,ny)

	if p.h>0 and (blocked or e.ft<=0) then
		local ax,ay=p.x-e.x,p.y-e.y
		if blocked then
			local odx=(e.dx>0) and 1 or (e.dx<0 and -1 or 0)
			local ody=(e.dy>0) and 1 or (e.dy<0 and -1 or 0)
			local tx_d,ty_d=0,0
			if odx!=0 then ty_d=(ay>=0) and 1 or -1
			else tx_d=(ax>=0) and 1 or -1 end
			if not try_tank_dir(e,tx_d,ty_d,spd)
			and not try_tank_dir(e,-tx_d,-ty_d,spd) then
				set_tank_dir(e,-odx,-ody,spd)
			end
		elseif abs(ax)>abs(ay) then
			set_tank_dir(e,(ax>=0) and 1 or -1,0,spd)
		else
			set_tank_dir(e,0,(ay>=0) and 1 or -1,spd)
		end
		e.ft=enraged and 35 or 50
	elseif not blocked then
		e.x,e.y=nx,ny
		if t%5==0 then mkdust(e) end
	end

	e.phase_t-=1
	if p.h>0 and e.phase_t<=0 then
		local ax,ay=p.x-e.x,p.y-e.y
		if abs(ax)>abs(ay) then
			set_tank_dir(e,(ax>=0) and 1 or -1,0,spd)
		else
			set_tank_dir(e,0,(ay>=0) and 1 or -1,spd)
		end
		fire_tank(e,enraged)
		e.phase_t=enraged and 38 or 55
	end
end

function update_heli(e)
	local enraged=e.h<e.max_h*0.5
	if enraged and t%5==0 then mkfumes(e) end

	if e.entering then
		local vx,vy=e.tx-e.x,e.ty-e.y
		local d=sqrt(vx*vx+vy*vy)
		if d>2 then
			e.dx,e.dy=(vx/d)*0.9,(vy/d)*0.9
			e.x+=e.dx
			e.y+=e.dy
		else
			e.entering=false
		end
	elseif p.h>0 then
		e.ang+=enraged and 0.011 or 0.008
		local tx=mid(10,p.x+cos(e.ang)*40,102)
		local ty=mid(12,p.y+sin(e.ang)*34,94)
		local vx,vy=tx-e.x,ty-e.y
		local d=sqrt(vx*vx+vy*vy)
		if d>1 then
			local sp=enraged and 0.95 or 0.8
			e.dx,e.dy=(vx/d)*sp,(vy/d)*sp
			e.x+=e.dx
			e.y+=e.dy
		end
	end

	-- helice girando: 78/110 horizontal, 106/108 vertical
	local ax=(p.h>0) and (p.x-e.x) or e.dx
	local ay=(p.h>0) and (p.y-e.y) or e.dy
	if abs(ax)>abs(ay) then
		e.sp=(flr(t/2)%2==0) and 78 or 110
		e.dirx,e.diry=ax<0,false
	else
		e.sp=(flr(t/2)%2==0) and 106 or 108
		e.dirx,e.diry=false,ay<0
	end

	if e.entering or p.h<=0 then return end

	if e.burst>0 then
		e.burst_t-=1
		if e.burst_t<=0 then
			local vx,vy=p.x-e.x-4,p.y-e.y-4
			local d=sqrt(vx*vx+vy*vy)
			if d==0 then d=1 end
			spawn_bullet(e,4,4,vx/d,vy/d,43,false,enraged and 4.0 or 3.4,false)
			mksmoke(8,8,e)
			e.burst-=1
			e.burst_t=7
		end
		return
	end

	e.phase_t-=1
	if e.phase_t<=0 then
		if e.atk%2==0 then
			e.burst,e.burst_t=3,1
		else
			local n=enraged and 8 or 6
			local a0=t/60
			for i=0,n-1 do
				local a=a0+i/n
				spawn_bullet(e,4,4,cos(a),sin(a),43,false,enraged and 2.8 or 2.4,true)
			end
			shake=max(shake,1.5)
		end
		e.atk+=1
		e.phase_t=enraged and 46 or 62
	end
end

function has_los(x1,y1,x2,y2)
	for k=1,3 do
		local f=k*0.25
		if fget(mget((x1+(x2-x1)*f+4)/8,(y1+(y2-y1)*f+4)/8),0) then
			return false
		end
	end
	return true
end

function upenemies()
	local dir={-1,1}
	local max_sim=min(1+flr((level+1)/2),4)
	local sp_int=max(15,35-level*2)
	local f_rate=max(12,22-level)

	if state=="game" then
		if ekilled<maxenemy then
			if #enemies<max_sim and t%sp_int==0 then
				mkenemies()
			end
		elseif is_boss_level() then
			if not boss_spawned then
				boss_spawned,boss_warn=true,60
			elseif boss_warn>0 then
				boss_warn-=1
				if boss_warn==0 then mkboss(get_boss_type()) end
			elseif boss==nil then
				state,exit_dir="level",rnd(dirs)
			end
		else
			state,exit_dir="level",rnd(dirs)
		end
	end

	for e in all(enemies) do
		local alive=true
		for b in all(bullets) do
			if coll(e,b) and b.id=="player" then
				local bdx,bdy=b.dx,b.dy
				del(bullets,b)
				e.flash=3
				e.h-=1
				if e.typ=="sdr" then
					local kx,ky=(bdx/6)*2,(bdy/6)*2
					if not hit(e.x+kx,e.y,7,7,0) then e.x+=kx end
					if not hit(e.x,e.y+ky,7,7,0) then e.y+=ky end
				end
				for i=1,rnd(5)+5 do mksparks(e) end
				if e.h<=0 then
					if e.boss then
						for i=1,3 do
							add(explosions,{x=e.x+rnd(16),y=e.y+rnd(16),r=12+flr(rnd(6)),typ="boss"})
						end
						if e.typ=="tank" then
							mkcorpses(e.x,e.y,{typ="jipe",id="enemy"})
						end
						mkdrop(e.x-6,e.y+4,"hp")
						mkdrop(e.x+10,e.y+4,"pwr")
						on_kill(e,(e.typ=="tank") and 10 or 15,true,true)
						shake=max(shake,6)
						boss=nil
					else
						mkexplosions(e)
						mkcorpses(e.x,e.y,e)
						local is_j=e.typ=="jipe"
						on_kill(e,is_j and 2 or 1,is_j)
						ekilled+=1
					end
					del(enemies,e)
					alive=false
					break
				end
			end
		end

		if alive then
			if e.typ=="tank" then
				update_tank(e)
			elseif e.typ=="heli" then
				update_heli(e)
			else
				if e.tsk=="fire" then
					if t%f_rate==0 and p.h>0 then fire(e) end
					e.ft-=1
					if e.ft<=0 then
						e.tsk,e.ft="walk",60
						if rnd()<0.5 then e.dx,e.dy=rnd(dir),0
						else e.dx,e.dy=0,rnd(dir) end
					end
				end

				local hox=(e.typ=="jipe") and 4 or 0
				if hit(e.x+e.dx+hox,e.y+hox,7,7,0) then
					e.dx,e.dy=0,rnd(dir)
				end
				if hit(e.x+hox,e.y+e.dy+hox,7,7,0) then
					e.dx,e.dy=rnd(dir),0
				end
				enedir(e)

				if p.h>0 and e.tsk=="walk" then
					if e.dx!=0 and abs(e.x-p.x)<7 and has_los(e.x,e.y,p.x,p.y) then
						e.tsk,e.dx,e.dy="fire",0,(e.y>p.y) and -1 or 1
						enedir(e)
					elseif e.dx==0 and abs(e.y-p.y)<7 and has_los(e.x,e.y,p.x,p.y) then
						e.tsk,e.dx,e.dy="fire",(e.x>p.x) and -1 or 1,0
						enedir(e)
					end
				end

				if e.tsk=="walk" then
					e.x+=e.dx
					e.y+=e.dy
					if e.typ=="jipe" then mkdust(e) end
				end
				if e.x>150 or e.x<-24 or e.y>150 or e.y<-24 then
					del(enemies,e)
				end
			end
		end
	end
end

function drheli_shadows()
	for e in all(enemies) do
		if e.typ=="heli" then
			fillp(0x5a5a.8)
			ovalfill(e.x+3,e.y+15,e.x+16,e.y+21,0)
			fillp()
		end
	end
end

function drenemies(air)
	for e in all(enemies) do
		if (e.typ=="heli")==air then
			local bob=air and (sin(t/25)*1.5) or 0
			aniwalk(e,true,e.flash>0 and t%2==0,bob)
		end
	end
end

function enedir(e)
	if e.typ=="sdr" then
		e.dirx,e.diry=false,false
		if e.dx==1 then e.sp=7 end
		if e.dx==-1 then e.sp=3 end
		if e.dy==1 then e.sp=5 end
		if e.dy==-1 then e.sp=1 end
	elseif e.typ=="jipe" then
		if e.dy==-1 then e.dirx,e.diry=false,true end
		if e.dy==1 then e.dirx,e.diry=false,false end
		if e.dx==-1 then e.dirx,e.diry=true,false end
		if e.dx==1 then e.dirx,e.diry=false,false end
		if e.dx!=0 then e.sp=66 end
		if e.dy!=0 then e.sp=64 end
	end
end

function invencible(p)
	if p.inv then p.t-=1 end
	if p.t<0 then p.t,p.inv=p.t0,false end
end

function aniwalk(p,is_en,fl,oy)
	local offy=oy or 0
	local sz=(p.typ=="jipe" or p.typ=="tank" or p.typ=="heli") and 2 or 1
	local s=p.sp
	if (p.typ=="sdr" or p.id=="player") and (p.dx!=0 or p.dy!=0) and t%8<4 and p.tsk=="walk" then
		s+=sz
	end
	if fl then
		for i=1,15 do pal(i,7) end
		spr(s,p.x,p.y+offy,sz,sz,p.dirx,p.diry)
	else
		spr_out(s,p.x,p.y+offy,sz,sz,p.dirx,p.diry,0)
		if is_en and p.typ=="sdr" then pal(11,8) end
		spr(s,p.x,p.y+offy,sz,sz,p.dirx,p.diry)
	end
	pal()
end

function on_kill(obj,pts,is_heavy,no_drop)
	local gained=pts*combo
	add_score(gained)
	add_ftxt(obj.x,obj.y,"+"..fmt_pts(gained),(combo>=3) and 10 or 7)
	combo=min(combo+1,8)
	combo_t=100
	shake=max(shake,is_heavy and 3 or 1)
	if not no_drop and rnd()<(is_heavy and 0.45 or 0.15) then
		mkdrop(obj.x,obj.y)
	end
end

function mkdrop(x,y,ftyp)
	local typ=ftyp or ((p.h<p.max_h*0.6 and rnd()<0.6) and "hp" or "pwr")
	add(drops,{x=mid(4,x,116),y=mid(4,y,116),typ=typ,sp=(typ=="hp") and 46 or 47,t=240,box={x1=0,y1=0,x2=7,y2=7}})
end

function updrops()
	for d in all(drops) do
		d.t-=1
		if p.h>0 and coll(p,d) then
			if d.typ=="hp" then
				p.h=min(p.h+3,p.max_h)
				add_ftxt(d.x,d.y,"+hp",11)
			else
				if pwr_t>0 then
					pwr_lvl=2
					add_ftxt(d.x,d.y,"triple!",9)
				else
					pwr_lvl=1
					add_ftxt(d.x,d.y,"rapid!",10)
				end
				pwr_t=300
			end
			del(drops,d)
		elseif d.t<0 then
			del(drops,d)
		end
	end
end

function drdrops()
	for d in all(drops) do
		if d.t>60 or t%6<3 then
			spr(d.sp,d.x,d.y+sin(t/20))
		end
	end
end

function add_ftxt(x,y,txt,c)
	add(ftxt,{x=mid(4,x,124-#txt*4),y=mid(10,y,118),txt=txt,c=c,t=24})
end

function upftxt()
	for f in all(ftxt) do
		f.y-=0.4
		f.t-=1
		if f.t<0 then del(ftxt,f) end
	end
end

function drftxt()
	for f in all(ftxt) do
		print_sh(f.txt,f.x,f.y,f.c)
	end
end

function mkexplosions(p)
	local big=p.typ=="jipe" or p.typ=="tank" or p.typ=="heli"
	local ct=big and 8 or 4
	add(explosions,{x=p.x+ct,y=p.y+ct,r=big and 14 or 10,typ=p.typ})
end

function upexplosions()
	for ex in all(explosions) do
		ex.r-=1
		if ex.r<0 then del(explosions,ex) end
	end
end

function drexplosions()
	local ca={7,8,9,10}
	for ex in all(explosions) do
		local c=(ex.typ=="jipe" or ex.typ=="tower" or ex.typ=="boss") and rnd(ca) or 8
		circfill(ex.x,ex.y,ex.r,c)
	end
end

function mksparks(p)
	local crx,cry,c=4,4,8
	if p.typ=="jipe" or p.typ=="tank" or p.typ=="heli" then
		crx,cry=8,8
	elseif p.typ=="bull" then
		c=13
		if p.dx==0 then cry=p.dy+4
		else crx=p.dx+4 end
	end
	add(sparks,{x=p.x+crx,y=p.y+cry,c=c,dx=rnd(2)-1,dy=rnd(2)-1,t=10})
end

function upsparks()
	for s in all(sparks) do
		s.t-=1
		s.x+=s.dx
		s.y+=s.dy
		if s.t<0 then del(sparks,s) end
	end
end

function drsparks()
	for s in all(sparks) do
		pset(s.x,s.y,s.c)
	end
end

function mkcorpses(x,y,obj)
	add(corpses,{x=x,y=y,sp=(obj.typ=="jipe") and 68 or 11,id=obj.id,t=90})
end

function upcorpses()
	for cr in all(corpses) do
		cr.t-=1
		if cr.sp!=68 then
			if cr.t==60 then cr.sp=12 end
			if cr.t==30 then cr.sp=13 end
		else
			mkfumes(cr)
		end
		if cr.t<0 then
			local cx=flr((cr.x+(cr.sp==68 and 8 or 4))/8)
			local cy=flr((cr.y+(cr.sp==68 and 8 or 4))/8)
			if cx>=0 and cx<=15 and cy>=0 and cy<=15 and fget(mget(cx,cy))==0 then
				mset(cx,cy,cr.sp==68 and 70 or 14)
			end
			if cr.id=="player" then state="over" end
			del(corpses,cr)
		end
	end
end

function drcorpses()
	for cr in all(corpses) do
		if cr.id=="player" then
			pal(8,11)
			spr(cr.sp,cr.x,cr.y)
			pal()
		elseif cr.sp==68 then
			pal(flr(rnd(15)),rnd({9,10}))
			spr(cr.sp,cr.x,cr.y,2,2)
			pal()
		else
			spr(cr.sp,cr.x,cr.y)
		end
	end
end

function mkdust(e)
	local dx,dy=7,-3
	if (e.sp==64 or e.sp==74) and e.diry then
		dx,dy=7,18
	elseif e.sp==66 or e.sp==76 then
		dx,dy=e.dirx and 18 or -3,7
	end
	add(dust,{x=e.x+dx,y=e.y+dy,r=5})
end

function updust()
	for d in all(dust) do
		d.r-=1
		if d.r<0 then del(dust,d) end
	end
end

function drdust()
	for d in all(dust) do
		local dx,dy=rnd(4)-2,rnd(4)-2
		circfill(d.x+dx,d.y+dy,d.r,6)
		fillp(✽)
		circfill(d.x+dx,d.y+dy,d.r,15)
		fillp()
	end
end

function mkfumes(p)
	add(fumes,{x=p.x+rnd(10)+3,y=p.y+8,t=10,dy=-1})
end

function upfumes()
	for f in all(fumes) do
		f.t-=1
		f.y+=f.dy
		f.x+=sin(t/30)
		if f.t<0 then del(fumes,f) end
	end
end

function drfumes()
	for f in all(fumes) do
		pset(f.x,f.y,13)
	end
end

function drhud()
	line(0,0,0,127,0)
	line(1,0,1,127,0)
	line(126,0,126,127,0)
	line(127,0,127,127,0)
	local hh=127*(max(0,p.h)/p.max_h)
	if hh>0 then
		line(0,127,0,127-hh,8)
		line(1,127,1,127-hh,8)
	end
	local eh=127*min(ekilled/maxenemy,1)
	if eh>0 then
		line(126,127,126,127-eh,11)
		line(127,127,127,127-eh,11)
	end

	local ht="lv"..level.." "..fmt_pts(score)
	drbar(3,2,#ht*4+3,9)
	print(ht,5,4,7)
	if combo>1 then
		local ct="x"..combo
		drbar(3,12,#ct*4+3,9)
		print(ct,5,14,10)
	end

	if pwr_t>0 then
		local bw=36*(pwr_t/300)
		local pc=(pwr_lvl>=2 and t%6<3) and 9 or 10
		drbar(74,2,50,9)
		print(pwr_lvl>=2 and "3x" or "rf",77,4,pc)
		rectfill(86,5,121,7,0)
		if bw>=1 then rectfill(86,5,85+bw,7,pc) end
	end

	if boss_warn>0 and t%12<8 then
		local wt=(get_boss_type()=="tank") and "warning: tank!" or "warning: heli!"
		local ww=#wt*4+5
		local wx=64-flr(ww/2)
		drbar(wx,26,ww,10)
		print(wt,wx+3,28,(t%6<3) and 8 or 10)
	end

	if boss!=nil then
		drbar(14,114,100,10)
		print(boss.typ,17,116,7)
		rectfill(36,117,110,121,0)
		local bw=75*(max(0,boss.h)/boss.max_h)
		if bw>=1 then
			rectfill(36,117,35+bw,121,(boss.h<boss.max_h*0.5 and t%4<2) and 10 or 8)
		end
	end
end

function mkmap(mx,my)
	mx,my=mx*16,my*16
	for cy=0,15 do
		for cx=0,15 do
			mset(mx+cx,my+cy,29)
		end
	end
	local tmp={{120,127,0,7},{0,7,8,15},{8,15,8,15},{16,23,8,15},{24,31,8,15}}
	local mc={{1,71},{2,20},{8,26},{9,27},{0,28},{15,29},{10,30},{11,31}}
	for cx=0,8,8 do
		for cy=0,8,8 do
			local sp=rnd(tmp)
			for y=sp[3],sp[4] do
				for x=sp[1],sp[2] do
					local c=sget(x,y)
					for m in all(mc) do
						if c==m[1] then
							mset(mx+x-sp[1]+cx,my+y-sp[3]+cy,m[2])
						end
					end
				end
			end
		end
	end
end

function corrmap(ox,oy)
	ox,oy=ox or 0,oy or 0
	local ex,ey=ox+15,oy+15
	for y=oy,ey do
		for x=ox,ex do
			local sp=mget(x,y)
			if sp==31 and y+1<=ey then
				mset(x,y+1,34)
			elseif sp==20 then
				for dy=0,1 do
					for dx=0,1 do
						if x+dx<=ex and y+dy<=ey then
							mset(x+dx,y+dy,20+dx+dy*2)
						end
					end
				end
			elseif sp==71 then
				for dy=0,2 do
					for dx=0,2 do
						if x+dx<=ex and y+dy<=ey then
							mset(x+dx,y+dy,71+dx+dy*16)
						end
					end
				end
			end
		end
	end
end

function draw_exit_arrow()
	if t%8<4 then
		pal(11,8)
		pal(6,9)
	end
	palt(15,true)
	local s=3*sin(t/60)
	if exit_dir=="up" then spr(44,60,10+s)
	elseif exit_dir=="down" then spr(44,60,110+s,1,1,false,true)
	elseif exit_dir=="left" then spr(45,10+s,60,1,1,true,false)
	elseif exit_dir=="right" then spr(45,110+s,60) end
	palt()
	pal()
end

function start_transition(dir)
	state,trans_dir,trans_off="transition",dir,0
	p_start_x,p_start_y,p.tsk=p.x,p.y,"walk"
	if dir=="up" then p.sp,p.dx,p.dy=1,0,-1
	elseif dir=="down" then p.sp,p.dx,p.dy=5,0,1
	elseif dir=="left" then p.sp,p.dx,p.dy=3,-1,0
	elseif dir=="right" then p.sp,p.dx,p.dy=7,1,0 end

	old_towers,old_corpses,old_drops=towers,corpses,drops
	towers,corpses,drops,bullets,smoke,enemies,explosions,sparks,dust,fumes={},{},{},{},{},{},{},{},{},{}
	boss,boss_spawned,boss_warn=nil,false,0

	mkmap(1,0)
	corrmap(16,0)
	p_end_x,p_end_y=find_safe_pos(dir,p.x,p.y)
	mktower(16,0)
end

function is_tile_safe(mx,my)
	local sp=mget(mx,my)
	return not fget(sp,0) and sp!=88
end

function find_safe_pos(dir,px,py)
	local vert=(dir=="up" or dir=="down")
	local fix=vert and ((dir=="up") and 14 or 1) or ((dir=="left") and 14 or 1)
	local base=flr((vert and px or py)/8)
	for off=0,15 do
		for sgn in all({1,-1}) do
			local c=base+off*sgn
			if c>=1 and c<=14 then
				local tx,ty=c,fix
				if not vert then tx,ty=fix,c end
				if is_tile_safe(16+tx,ty) then return tx*8,ty*8 end
			end
		end
	end
	local fc=mid(1,base,14)
	local tx,ty=fc,fix
	if not vert then tx,ty=fix,fc end
	mset(16+tx,ty,29)
	return tx*8,ty*8
end

function update_transition()
	trans_off+=trans_spd
	upftxt()
	local prog=min(trans_off/128,1)
	p.x=p_start_x+(p_end_x-p_start_x)*prog
	p.y=p_start_y+(p_end_y-p_start_y)*prog

	if trans_off>=128 then
		for y=0,15 do
			for x=0,15 do
				mset(x,y,mget(x+16,y))
			end
		end
		if had_towers and #old_towers==0 then
			add_score(3)
			add_ftxt(p_end_x,p_end_y-8,"clear!+"..fmt_pts(3),10)
		end
		if p.h<p.max_h then
			p.h=min(p.h+1,p.max_h)
			add_ftxt(p_end_x,p_end_y,"+1 hp",11)
		end
		old_towers,old_corpses,old_drops={},{},{}
		had_towers=#towers>0
		ekilled,level,maxenemy=0,level+1,maxenemy+2
		p.x,p.y,p.dx,p.dy,state=p_end_x,p_end_y,0,0,"game"
	end
end

function get_scroll_offsets()
	local ox,oy,nx,ny=0,0,0,0
	if trans_dir=="up" then oy,ny=trans_off,trans_off-128
	elseif trans_dir=="down" then oy,ny=-trans_off,128-trans_off
	elseif trans_dir=="left" then ox,nx=trans_off,trans_off-128
	elseif trans_dir=="right" then ox,nx=-trans_off,128-trans_off end
	return ox,oy,nx,ny
end

function draw_transition()
	local ox,oy,nx,ny=get_scroll_offsets()
	apply_biome_pal(level)
	map(0,0,ox,oy,16,16)
	pal()
	apply_biome_pal(level+1)
	map(16,0,nx,ny,16,16)
	pal()

	for tw in all(old_towers) do spr(tw.sp+tw.ta,tw.x+ox,tw.y+oy) end
	for d in all(old_drops) do spr(d.sp,d.x+ox,d.y+oy) end
	for cr in all(old_corpses) do
		local sz=(cr.sp==68) and 2 or 1
		spr(cr.sp,cr.x+ox,cr.y+oy,sz,sz)
	end
	for tw in all(towers) do spr(tw.sp+tw.ta,tw.x+nx,tw.y+ny) end
	drplayer()
end

function fmt_pts(v)
	return (v==0) and "0" or v.."00"
end

function add_score(pts)
	score=(score>32767-pts) and 32767 or score+pts
	if score>hiscore then
		hiscore=score
		dset(0,hiscore)
	end
end

function distance(x1,y1,x2,y2)
	local dx,dy=x2-x1,y2-y1
	if abs(dx)>160 then dx=160 end
	return sqrt(dx*dx+dy*dy)
end

--collision map entities
function hit(x,y,w,h,flag)
	for i=x,x+w,w do
		if fget(mget(i/8,y/8),flag) or fget(mget(i/8,(y+h)/8),flag) then
			return true
		end
	end
	return false
end

function hit_area(x,y,w,h,flag)
	for ty=flr(y/8),flr((y+h)/8) do
		for tx=flr(x/8),flr((x+w)/8) do
			if fget(mget(tx,ty),flag) then return true end
		end
	end
	return false
end

--collision sprite based entities
function abs_box(s)
	return {x1=s.box.x1+s.x,y1=s.box.y1+s.y,x2=s.box.x2+s.x,y2=s.box.y2+s.y}
end

function coll(a,b)
	local box_a,box_b=abs_box(a),abs_box(b)
	return not (box_a.x1>box_b.x2 or box_a.y1>box_b.y2 or box_b.x1>box_a.x2 or box_b.y1>box_a.y2)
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
fffffffffffffffffff44fff166666611666666116666661166666611666666116666661166666611666666100000000ff7bb7fffff6b7ff2222222200222200
fffd1ddddd1ddfff6ff44fff616666166166661661666616616666166166661661666616616666166166661600000000f7bbbb7fffff6b7f27777772022aa200
ffdd1111dd1111fffff44fff6668866666658866666556666665566666655666666556666665566666885666000000007b6bb6b7766666b72778877202222200
f111166611161ddffff44ffa665885666658886666558866665585666658856666585566668855666688856600087000b66bb66b6bbbbbbb27888872022aa200
fd11661166661ddffff44fff6658856666558566665588666658886666588566668885666688556666585566000e80006f6bb6f66bbbbbbb2788887202222200
fdd166111116111ffff44fff666556666665566666655666666588666668866666885666666556666665566600000000ff6bb6ff766666b727788772022aa200
fdd16666116661dfff4444ff616666166166661661666616616666166166661661666616616666166166661600000000ff6bb6ffffff6b7f2777777202222200
f1116116666161dff445544f166666611666666116666661166666611666666116666661166666611666666100000000ff7667fffff6b7ff2222222202222200
fd161166611611df0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
f116666666661ddf0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
fd11611611661ddf0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
fdd16666116611df0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
fdd161116661111f0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ff1111dd1111ddff0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
fffdd1ddddd1dfff0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
ffffffffffffffff0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000008888800000000000000000000000000080888000000600000000dd1ddd1ffffffffddd1ddd0000008888800000000000000000000000000000000000005
000188555881000000000000000000000c018000088100000000600d1dd11111551155551dd11111000188888881000000000000000000000000000000000050
000188555881000000000000000000000000005050810c000d60d0001111555555555115111151dd001188888881100000000000000000000000011111111500
000188858881000000111000000111d0000100a00081000000060000d115511551151115555551dd001188222881100000111111111100000000000010105000
000088858880000000888822c88888d0000008a54000080000000000dd1551155115555551115111001182222281100001111111111112000000000088850000
000022252220000008888822ccddd850800000900e900000060d0d00dd155555555511115115551d001182222281100008888888888882002200000888588000
000022222220000008558822ccd6d8500000e99240a00080000006001115115511111dd15555151d0011822222811000888822288ddd85002200008885cc8800
0000ccccccc0000008555552ccd6d8500000eac440040880d00d000d115555551ddd1ddd555555110011882228811000888222228d6d85002888888858cc8800
00008ccccc80000008558822ccd6d8500000a044ce04080000000000f511511d00000000d151115f001188828881100088822222222222222888888588cc8800
00008ddddd80000008888822ccddd85000000d0d0000000000000000f51151dd00000000d151155f00118dd2dd811000888222228d6d85002000005888cc8800
00018d666d81000000888822c88888d080000d600080000000000000f55551dd000000001155555f00118d626d811000888822288ddd85002000050888888000
00018ddddd81000000111000000111d008000d9dd001000000000000f111511100000000d115511f00118dd2dd81100008888888888882002000500088880000
00018888888100000000000000000000000000a90001000000000000f115551d00000000dd15511f000188828881000001111111111112000005000010010000
000dd55555dd00000000000000000000000d059050d0000000000000f555151d00000000dd15555f000225525522000000111111111100000050011111111100
00000000000000000000000000000000000000000000000000000000f555151d00000000d115115f000000020000000000000000000000000500000000000000
00000000000000000000000000000000000000000000000000000000f5555511000000001155555f000000020000000000000000000000005000000000000000
55555550005510000000000000000000000000000000000000000000d1511155ddd1ddd155555511500022222220000000002222222000055000000000000000
11511110055510000000000000000000000000000000000000000000d15115551dd111115511511d050000088220000000000008822000500500000000000000
015100000555100000000000000000000000000000000000000000001155555111115555555551dd005000088000000000000008800005000050011111111100
01510551051110000000000000000000000000000000000000000000d115115555555115511551dd000500088000000000000008800050000005000010100000
01510551051000000000000000000000000000000000000000000000dd155555511151155115511d000050088000000000000008800500000000500088880000
00000111000000000000000000000000000000000000000000000000dd1511115115555555551111001005088000010000100008805001002200050888888000
0055500000000000000000000000000000000000000000000000000011111dd15555115511111dd1001000588800010000100088850001002200005888cc8800
0550000000000000000000000000000000000000000000000000000001dd1dddffffffff1ddd1dd0001008858880010000100888588001002888888588cc8800
05500505100000000000000000000000000000000000000000000000000000000000000000000000001188885888110000118885888811002888888858cc8800
00551505100000000000000000000000000000000000000000000000000000000000000000000000001088888588010000108858888801002000008885cc8800
00551555155155100000000000000000000000000000000000000000000000000000000000000000001088cccc581100001085cccc8811002000000888588000
55510515155155100000000000000000000000000000000000000000000000000000000000000000001188cccc850100001158cccc8801002000000088850000
11100000011111100000000000000000000000000000000000000000000000000000000000000000001008888880510000150888888001000000000010015000
00555055100000000000000000000000000000000000000000000000000000000000000000000000001000888800050000500088880001000000011111111500
00151051105500000000000000000000000000000000000000000000000000000000000000000000000000000000005005000000000000000000000000000050
00151055105100000000000000000000000000000000000000000000000000000000000000000000000000000000000550000000000000000000000000000005
__gff__
0000000000000000000000000000000000000000010101010001000000000000010101000000000000000000000000000101000000000000000000000000000000000000000000010001000000000000000000000000000000000000000000000000000000000001000100000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
