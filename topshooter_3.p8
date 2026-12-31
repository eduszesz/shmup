pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--topshooter
--by eduszesz

function _init()
	t=0
	dirs=split"up,down,left,right"
	cartdata"eduszesz_topshooter_v2"
	hiscore=dget(0)
	initialize()
end

function _update()
	t+=1
	if (state=="start" or state=="over" or state=="win") and btnp(🅾️) and (state!="win" or boss_warn<=0) then
		if state=="start" then state="game" music(0,0,3) else initialize() end
	end
	if state=="transition" then update_transition()
	elseif state!="start" and state!="over" then update_game() end
end

function _draw()
	cls(split"15,9,1,6"[flr((level-1)/2)%4+1])
	local sx,sy=0,0
	if shake>0 then sx,sy=rnd(shake*2)-shake,rnd(shake*2)-shake end

	camera(sx,sy)
	if state=="transition" then
		draw_transition()
	else
		apply_biome_pal(level) map(0,0,0,0,16,16) pal()
		if state=="game" or state=="level" or state=="win" then
			draw_game()
			if state=="level" then draw_exit_arrow() end
		end
	end
	camera()

	if state!="start" and state!="over" then
		if state!="win" then drhud() end
		for f in all(ftxt) do
			for d=-1,1,2 do print(f.txt,f.x+d,f.y,0) print(f.txt,f.x,f.y+d,0) end
			print(f.txt,f.x,f.y,f.c)
		end
	end

	if state=="start" then
		drlogo(34,6+flr(sin(t/90)+0.5))
		drbarc(76,73,"press 🅾️ to start",7)
		drbarc(88,81,"❎ shoot 🅾️ strafe",7)
		if hiscore>0 then
			local hs="hi:"..fmt_pts(hiscore)
			drbarc(100,#hs*4+3,hs,10)
		end
	elseif state=="over" or state=="win" then
		local w,s1,s2=state=="win","score:"..fmt_pts(score).."  lv:"..level,"hi:"..fmt_pts(hiscore)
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
	for i=1,#s do
		w+=ord(s,i)>=128 and 8 or 4
	end
	return max(0,w-1)
end

function cprint(s,y,c) print(s,64-flr(txtw(s)/2),y,c) end
function drbarc(y,w,s,c) drbar(64-flr(w/2),y,w,9) cprint(s,y+2,c) end
function pal_all(c) for i=1,15 do pal(i,c) end end

function drlogo(x,y)
	local f={
		t="11110110011001100110",
		o="11111001100110011111",
		p="11111001111110001000",
		s="11111000111100011111",
		h="10011001111110011001",
		e="11111000111010001111",
		r="11111001111010101001"
	}
	local function dw(w,y0,s,st)
		local x0=64-flr(((#w-1)*st+4*s+2)/2)
		for p=0,2 do
			for i=1,#w do
				local g,bx=f[sub(w,i,i)],x0+(i-1)*st
				for r=0,4 do
					for c=0,3 do
						if sub(g,r*4+c+1,r*4+c+1)=="1" then
							local px,py=bx+c*s,y0+r*s
							if p==0 then
								for d=0,2 do
									rectfill(px+d-1,py+d-1,px+s+d,py+s+d,0)
								end
							elseif p==1 then
								for d=1,2 do
									rectfill(px+d,py+d,px+s-1+d,py+s-1+d,1)
								end
							else
								rectfill(px,py,px+s-1,py+s-1,10)
							end
						end
					end
				end
			end
		end
	end
	dw("top",y+5,5,25)
	dw("shooter",y+39,3,17)
end

function initialize()
	sfx_p={0,0}
	music(-1)
	frate,state,level,maxenemy,ekilled,score,combo,combo_t,shake,pwr_t,pwr_lvl=0,"start",1,10,0,0,1,0,0,0,0
	boss,boss_spawned,boss_warn,exit_dir,trans_dir,trans_off=nil,false,0,"up","up",0
	p={x=64,y=64,sp=1,dx=0,dy=0,h=10,max_h=10,t=15,inv=false,tsk="walk",id="player",dirx=false,diry=false,bx=1,bw=5,sz=1}
	bullets,smoke,enemies,explosions,sparks,corpses,dust,fumes,towers,drops,ftxt,old_towers,old_corpses,old_drops={},{},{},{},{},{},{},{},{},{},{},{},{},{}
	mkmap(0,0) corrmap(0,0) mktower(0)
	had_towers=#towers>0
	if not is_tile_safe(8,8) then mset(8,8,29) end
end

function get_boss_type()
	return level==12 and "mega" or flr(level/2)%2==1 and "tank" or "heli"
end

function apply_biome_pal(lv)
	local s=split"-,15|9|10|15|9|4|4|2|13|5|1|0,15|1|10|13|9|5|13|5,15|6|6|13|10|7|9|4|1|0"[flr((lv-1)/2)%4+1]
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

function spr_out(s,x,y,w,fx,fy)
	pal_all(0)
	for d=-1,1,2 do spr(s,x+d,y,w,w,fx,fy) spr(s,x,y+d,w,w,fx,fy) end
	pal()
end

function up_fx(tb)
	for v in all(tb) do
		v.r-=1
		if v.r<0 then
				del(tb,v)
		end
	end
end

function psfx(n,ch,pr)
	if stat(46+ch)<0 or pr>=sfx_p[ch-1] then
		sfx_p[ch-1]=pr
		sfx(n,ch)
	end
end

function update_game()
	shake=max(0,shake-0.5)
	if state=="win" then
		boss_warn=max(0,boss_warn-1)
	else
		combo_t=max(0,combo_t-1)
		if combo_t==0 then combo=1 end
		pwr_t=max(0,pwr_t-1)
		if pwr_t==0 then pwr_lvl=0 end
		for e in all(enemies) do e.flash=max(0,e.flash-1) end
		upplayer()
		if state=="transition" then return end
		updbullets() upenemies() upcorpses() up_fx(dust) uptowers() updrops()
	end
	up_fx(smoke) up_fx(explosions)
	for tb in all({sparks,fumes,ftxt}) do
		for v in all(tb) do
			v.t-=1 v.y+=v.dy
			if v.dx then v.x+=v.dx else v.x+=sin(t/30) end
			if v.t<0 then del(tb,v) end
		end
	end
end

function draw_game()
	for cr in all(corpses) do
		local j=cr.sp==68
		if cr.id=="player" then pal(8,11) elseif j then pal(flr(rnd(15)),rnd({9,10})) end
		spr(cr.sp,cr.x,cr.y,j and 2 or 1,j and 2 or 1) pal()
	end
	for d in all(dust) do
		local x,y=d.x+rnd(4)-2,d.y+rnd(4)-2
		circfill(x,y,d.r,6) fillp(✽) circfill(x,y,d.r,15) fillp()
	end
	for d in all(drops) do
		if d.t>60 or t%6<3 then spr(d.sp,d.x,d.y+sin(t/20)) end
	end
	for e in all(enemies) do
		if e.typ=="heli" then fillp(0x5a5a.8) ovalfill(e.x+3,e.y+15,e.x+16,e.y+21,0) fillp() end
	end
	drenemies(false)
	for tw in all(towers) do
		local s=tw.sp+tw.ta
		if tw.flash>0 and t%2==0 then pal_all(7) else spr_out(s,tw.x,tw.y,1) end
		spr(s,tw.x,tw.y) pal()
	end
	for f in all(fumes) do pset(f.x,f.y,13) end
	if p.h>0 then aniwalk(p,false,p.inv and t%4<2) end
	drenemies(true)
	for b in all(bullets) do
		if b.big then
			local cx,cy=b.x+4,b.y+4
			circfill(cx,cy,3,0) circfill(cx,cy,2,t%4<2 and 10 or 8) pset(cx,cy,7)
		else
			spr_out(b.sp,b.x,b.y,1)
			if b.pwr then pal(8,10) pal(14,9) end
			spr(b.sp,b.x,b.y) pal()
		end
	end
	for s in all(sparks) do pset(s.x,s.y,s.c) end
	for s in all(smoke) do circfill(s.x,s.y,s.r,7) end
	local ca=split"7,8,9,10"
	for ex in all(explosions) do
		circfill(ex.x,ex.y,ex.r,ex.typ=="sdr" and 8 or rnd(ca))	
	end
end

function upplayer()
	if p.inv then
		p.t-=1
		if p.t<0 then p.t,p.inv=15,false end
	end
	p.dx,p.dy=0,0
	local st=btn(🅾️)
	for i=0,3 do
		if btn(i) then
			if i<2 then p.dx=i*2-1 else p.dy=i*2-5 end
			if not st then p.sp=split"3,7,1,5"[i+1] end
		end
	end
	if btn(❎) and frate<=0 and p.h>0 then
		if pwr_lvl!=1 or t%3==0 then psfx(0,2,2) end
		fire(p)
		frate=pwr_lvl==1 and 1 or pwr_lvl>=2 and 2 or 3
	end
	frate=max(0,frate-1)

	local px,py=p.x,p.y
	if hit(px+p.dx+1,py+1,5,5) then p.dx=0 end
	if hit(px+1,py+p.dy+1,5,5) then p.dy=0 end

	for b in all(bullets) do
		if coll(p,b) and b.id=="enemy" and p.h>0 then
			del(bullets,b)
			if not p.inv then
				p.inv,p.t,p.h,shake=true,15,p.h-1,max(shake,2.5)
				psfx(1,2,1)
				for i=1,rnd(5)+5 do mksparks(p) end
				if p.h<1 then
					music(-1,500)
					psfx(5,3,5)
					shake=max(shake,4)
					mkexplosions(p)
					add(corpses,{x=px,y=py,sp=11,id="player",t=90})
					p.x,p.y=-500,-500
				end
			end
		end
	end

	if p.h>0 then
		for e in all(enemies) do
			if e.typ!="heli" and coll(p,e) then
				local c=e.sz*4
				local kx,ky=p.x+4>e.x+c and 2 or -2,p.y+4>e.y+c and 2 or -2
				if not hit(p.x+kx+1,p.y+1,5,5) then p.x+=kx end
				if not hit(p.x+1,p.y+ky+1,5,5) then p.y+=ky end
			end
		end
		p.x,p.y=mid(0,p.x+p.dx,120),mid(0,p.y+p.dy,120)
		if state=="level" and (
			(exit_dir=="up" and p.y<=0 and btn(2))
			or (exit_dir=="down" and p.y>=120 and btn(3))
			or (exit_dir=="left" and p.x<=0 and btn(0))
			or (exit_dir=="right" and p.x>=120 and btn(1))
		) then start_transition(exit_dir) end
	end
end

function updbullets()
	for b in all(bullets) do
		local nx,ny=b.x+b.dx,b.y+b.dy
		if (abs(b.x-b.ix)>10 or abs(b.y-b.iy)>10) and (hit(nx+2,b.y+2,2,2) or hit(b.x+2,ny+2,2,2)) then
			mksparks(b) del(bullets,b) psfx(1,2,1)
		else
			b.x,b.y=nx,ny
			if nx<-8 or nx>128 or ny<-8 or ny>128 then del(bullets,b) end
		end
	end
end

function sbul(p,ox,oy,dx,dy,sp,ip,v,bg)
	v=v or 6
	add(bullets,{x=p.x+ox,y=p.y+oy,sp=sp,dx=dx*v,dy=dy*v,ix=p.x+ox,iy=p.y+oy,id=p.id,pwr=ip,big=bg,typ="bull",bx=2,bw=4,sz=1})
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
	if tg then aim_shot(p,3,3,tg.x+3,tg.y+3,6) add(smoke,{r=3,x=p.x+3,y=p.y+3}) return end
	local k=p.sp<9 and flr((p.sp+1)/2) or p.sp==64 and (p.diry and 5 or 6) or p.dirx and 7 or 8
	local dx,dy,ox,oy,sox,soy,sp=unpack(split(split"0|-1|2|-4|5|0|9,-1|0|-2|-2|0|2|10,0|1|-2|4|2|8|9,1|0|2|1|8|5|10,0|-1|4|2|7|7|9,0|1|3|6|7|7|9,-1|0|0|3|6|7|10,1|0|7|4|9|7|10"[k],"|"))
	local ip=p.id=="player" and pwr_lvl>0
	sbul(p,ox,oy,dx,dy,sp,ip)
	if ip and pwr_lvl>=2 then
		for d=-1,1,2 do
			local s=0.32*d
			sbul(p,ox,oy,dx*0.95-dy*s,dy*0.95+dx*s,sp,true)
		end
	end
	add(smoke,{r=3,x=p.x+sox,y=p.y+soy})
end

function mktower(ox)
	for y=0,15 do
		for x=0,15 do
			if mget(ox+x,y)==88 then
				add(towers,{x=x*8,y=y*8,sp=35,h=6+flr(level/2),ta=0,flash=0,id="enemy",typ="tower",bw=7,sz=1})
				mset(ox+x,y,24)
			end
		end
	end
end

function uptowers()
	local rate=max(35,62-level*3)
	for tw in all(towers) do
		tw.flash=max(0,tw.flash-1)
		if t%rate==0 and p.h>0 and distance(tw.x,tw.y,p.x,p.y)<52 then
			fire(tw,p)
			psfx(4,3,1)
		end
		for b in all(bullets) do
			if coll(b,tw) and b.id=="player" then
				del(bullets,b) tw.flash,tw.h=3,tw.h-1
				psfx(1,2,1)
				for i=1,rnd(5)+5 do mksparks(tw) end
				if tw.h<=0 then
					mkexplosions(tw) on_kill(tw,3,true)
					if state=="game" then ekilled+=1 end
					del(towers,tw) break
				end
			end
		end
		if t%5==0 then tw.ta=(tw.ta+1)%8 end
	end
end

function mkenemies(ft)
	local pi,ij=flr(rnd(4))+1,ft=="jipe" or (not ft and rnd()<min(0.25+level*0.07,0.6))
	local sz,off=ij and 2 or 1,ij and 16 or 10
	local x,y,dx,dy,sp,drx,dry=rnd(104)+8,rnd(104)+8,0,0,1,false,false
	if pi==1 then y,dy,sp=-off,1,ij and 64 or 5
	elseif pi==2 then y,dy,sp,dry=130,-1,ij and 64 or 1,ij
	elseif pi==3 then x,dx,sp=-off,1,ij and 66 or 7
	else x,dx,sp,drx=130,-1,ij and 66 or 3,ij end
	add(enemies,{sp=sp,x=x,y=y,dx=dx,dy=dy,h=ij and 4+flr((level-1)/2) or 2+flr((level-1)/3),ft=60,flash=0,tsk="walk",id="enemy",typ=ij and "jipe" or "sdr",dirx=drx,diry=dry,bw=7*sz,sz=sz})
end

function mkboss(typ)
	local b={typ=typ,id="enemy",boss=true,tsk="walk",ft=45,phase_t=40,burst=0,burst_t=0,atk=0,flash=0,entering=true,bx=1,bw=13,sz=2}
	if typ=="tank" then
		local cands={}
		for s=1,4 do
			for pos=2,12 do
				local tx,ty=s<3 and pos or s==3 and 1 or 13,s>=3 and pos or s==1 and 1 or 13
				local ok=true
				for dy=0,1 do for dx=0,1 do if not is_tile_safe(tx+dx,ty+dy) then ok=false end end end
				if ok and distance(tx*8,ty*8,p.x,p.y)>32 then add(cands,{s,tx*8,ty*8}) end
			end
		end
		local s,ex,ey=1,56,8
		if #cands>0 then s,ex,ey=unpack(rnd(cands))
		else for dy=0,2 do mset(7,dy,29) mset(8,dy,29) end end
		local r=split(split("0|-16|0|0.5|46|0|0,0|128|0|-0.5|46|1|0,-16|0|0.5|0|96|0|0,128|0|-0.5|0|96|0|1")[s],"|")
		b.h,b.tx,b.ty,b.x,b.y,b.dx,b.dy,b.sp,b.diry,b.dirx=18+level*4,ex,ey,s<3 and ex or r[1],s>=3 and ey or r[2],r[3],r[4],r[5],r[6]==1,r[7]==1
	elseif typ=="mega" then
		b.h,b.x,b.y,b.dx,b.dy,b.tx,b.ty,b.sp,b.bx,b.bw,b.sz=100,48,-32,0,0.45,48,8,74,3,25,4
		for ty=0,7 do for tx=0,15 do if mget(tx,ty)!=24 then mset(tx,ty,29) end end end
		for i=1,4 do add(explosions,{x=16+rnd(96),y=8+rnd(30),r=10+flr(rnd(6)),typ="boss"}) end
	else
		local r=split(split("56|-20|98|0|0,56|132|98|1|0,-20|56|78|0|0,132|56|78|0|1")[flr(rnd(4))+1],"|")
		b.h,b.ang,b.tx,b.ty,b.dx,b.dy,b.x,b.y,b.sp,b.diry,b.dirx=22+level*4,rnd(1),56,32,0,0,r[1],r[2],r[3],r[4]==1,r[5]==1
	end
	b.max_h,boss=b.h,b
	add(enemies,b)
	shake=max(shake,typ=="mega" and 6 or 3)
end

function set_tank_dir(e,dx,dy,spd)
	e.dx,e.dy,e.sp,e.dirx,e.diry=dx*spd,dy*spd,dy!=0 and 46 or 96,dx<0,dy<0
end

function tank_blocked(x,y)
	if x<2 or x>110 or y<2 or y>110 then return true end
	for ty=flr((y+1)/8),flr((y+14)/8) do
		for tx=flr((x+1)/8),flr((x+14)/8) do
			if fget(mget(tx,ty),0) then return true end
		end
	end
end

function aim_tank(e,spd)
	local ax,ay=p.x-e.x,p.y-e.y
	if abs(ax)>abs(ay) then set_tank_dir(e,ax>=0 and 1 or -1,0,spd)
	else set_tank_dir(e,0,ay>=0 and 1 or -1,spd) end
end

function update_tank(e)
	local en=e.h<e.max_h*0.5
	local spd=en and 0.65 or 0.5
	if en and t%6==0 then mkfumes(e) end
	if e.entering then
		e.x+=e.dx e.y+=e.dy
		if t%4==0 then mkdust(e) end
		if t%60==0 then sfx"10" end
		if (e.dx>0 and e.x>=e.tx) or (e.dx<0 and e.x<=e.tx) or (e.dy>0 and e.y>=e.ty) or (e.dy<0 and e.y<=e.ty) then
			e.x,e.y,e.entering=e.tx,e.ty,false
		end
		return
	end
	e.ft-=1
	local nx,ny=e.x+e.dx,e.y+e.dy
	local blk=tank_blocked(nx,ny)
	if p.h>0 and (blk or e.ft<=0) then
		if blk then
			local odx,ody=e.dx>0 and 1 or e.dx<0 and -1 or 0,e.dy>0 and 1 or e.dy<0 and -1 or 0
			local tx,ty=odx==0 and (p.x>=e.x and 1 or -1) or 0,odx!=0 and (p.y>=e.y and 1 or -1) or 0
			set_tank_dir(e,tx,ty,spd)
			if tank_blocked(e.x+e.dx,e.y+e.dy) then
				set_tank_dir(e,-tx,-ty,spd)
				if tank_blocked(e.x+e.dx,e.y+e.dy) then set_tank_dir(e,-odx,-ody,spd) end
			end
		else aim_tank(e,spd) end
		e.ft=en and 35 or 50
	elseif not blk then
		e.x,e.y=nx,ny
		if t%5==0 then
			mkdust(e)
		end
		if t%32==0 then psfx(10,2,1) end
	end
	e.phase_t-=1
	if p.h>0 and e.phase_t<=0 then
		aim_tank(e,spd)
		local k=e.sp==46 and (e.diry and 1 or 2) or (e.dirx and 3 or 4)
		local dx,dy,ox,oy,sox,soy=unpack(split(split"0|-1|4|-3|7|0,0|1|4|12|7|16,-1|0|-3|4|0|8,1|0|12|4|16|8"[k],"|"))
		local v,sk,c=en and 4.1 or 3.4,en and 0.28 or 0.34,en and 0.96 or 0.94
		for s=-1,1 do
			local cc=s==0 and 1 or c
			sbul(e,ox,oy,dx*cc-dy*sk*s,dy*cc+dx*sk*s,43,false,v-abs(s)*0.3,true)
		end
		add(smoke,{r=3,x=e.x+sox,y=e.y+soy})
		shake=max(shake,1.5)
		e.phase_t=en and 38 or 55
	end
end

function update_mega(e)
	local en=e.h<e.max_h*0.5
	if en then
		if not e.enr then
			psfx(3,3,2)
			e.enr,shake=true,max(shake,5)
			mkdrop(e.x+12,e.y+36,"hp") mkdrop(e.x+2,e.y+36,"pwr")
			add(explosions,{x=e.x+16,y=e.y+16,r=16,typ="boss"})
		end
		if t%4==0 then	mkfumes(e)	end
	end
	if e.entering then
		e.y+=e.dy
		if t%4==0 then mkdust(e) end
		if t%32==0 then psfx(10,2,1) end
		if e.y>=e.ty then e.y,e.entering,e.dx=e.ty,false,0.45 end
		return
	end
	local spd=en and 0.7 or 0.45
	e.dx=e.dx<0 and -spd or spd
	e.x+=e.dx
	if e.x<=6 or e.x>=90 then e.x,e.dx=mid(6,e.x,90),-e.dx end
	e.y=10+sin(t/120)*6
	if t%5==0 then mkdust(e) end
	if t%32==0 then psfx(10,2,1) end
	if p.h<=0 then return end
	if e.burst>0 then
		e.burst_t-=1
		if e.burst_t<=0 then
			local ox=e.burst%2==0 and 2 or 22
			aim_shot(e,ox,20,p.x+4,p.y+4,en and 3.8 or 3.1)
			add(smoke,{r=3,x=e.x+ox+4,y=e.y+24})
			e.burst-=1 e.burst_t=7
		end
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
			add(smoke,{r=3,x=e.x+16,y=e.y+30}) shake=max(shake,2)
		elseif m==1 then e.burst,e.burst_t=en and 5 or 3,1
		else
			ring_shot(e,12,12,en and 10 or 8,t/50,en and 2.5 or 2.1)
			if #enemies<3 then mkenemies"sdr" end
		end
		e.atk+=1 e.phase_t=en and 42 or 60
	end
end

function update_heli(e)
	local en=e.h<e.max_h*0.5
	if t%4==0 then psfx(7,2,0) end
	if en and t%5==0 then mkfumes(e) end
	local tx,ty,sp=e.tx,e.ty,0.9
	if not e.entering and p.h>0 then
		e.ang+=en and 0.011 or 0.008
		tx,ty,sp=mid(10,p.x+cos(e.ang)*40,102),mid(12,p.y+sin(e.ang)*34,94),en and 0.95 or 0.8
	end
	if e.entering or p.h>0 then
		local vx,vy=tx-e.x,ty-e.y
		local d=sqrt(vx*vx+vy*vy)
		if d>(e.entering and 2 or 1) then
			e.dx,e.dy=vx/d*sp,vy/d*sp
			e.x+=e.dx e.y+=e.dy
		else e.entering=false end
	end
	-- helice: 78/110 horiz, 98/100 vert
	local ax,ay=p.h>0 and p.x-e.x or e.dx,p.h>0 and p.y-e.y or e.dy
	local h=abs(ax)>abs(ay)
	e.sp=(flr(t/2)%2==0) and (h and 78 or 98) or (h and 110 or 100)
	e.dirx,e.diry=h and ax<0,not h and ay<0
	if e.entering or p.h<=0 then return end
	if e.burst>0 then
		e.burst_t-=1
		if e.burst_t<=0 then
			aim_shot(e,4,4,p.x,p.y,en and 4 or 3.4)
			add(smoke,{r=3,x=e.x+8,y=e.y+8})
			e.burst-=1 e.burst_t=7
		end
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
	if e.typ=="sdr" then e.dirx,e.diry,e.sp=false,false,e.dx!=0 and (e.dx>0 and 7 or 3) or (e.dy>0 and 5 or 1)
	else e.dirx,e.diry,e.sp=e.dx<0,e.dy<0,e.dx!=0 and 66 or 64 end
end

function upenemies()
	local dir,max_sim,sp_int,f_rate={-1,1},min(1+flr((level+1)/2),4),max(15,35-level*2),max(12,22-level)
	if state=="game" then
		if ekilled<maxenemy then
			if #enemies<max_sim and t%sp_int==0 then mkenemies() end
		elseif level%2==0 then
			if not boss_spawned then boss_spawned,boss_warn=true,60
				psfx(9,3,4)
			elseif boss_warn>0 then
				boss_warn-=1
				if boss_warn==0 then mkboss(get_boss_type()) end
			elseif not boss then state,exit_dir="level",rnd(dirs) end
		else state,exit_dir="level",rnd(dirs),psfx(6,3,4) end
	end

	for e in all(enemies) do
		local alive=true
		for b in all(bullets) do
			if coll(e,b) and b.id=="player" then
				local kx,ky=b.dx/3,b.dy/3
				del(bullets,b) e.flash,e.h=3,e.h-1
				if e.typ=="sdr" then
					if not hit(e.x+kx,e.y,7,7) then e.x+=kx end
					if not hit(e.x,e.y+ky,7,7) then e.y+=ky end
				end
				psfx(1,2,1)
				for i=1,rnd(5)+5 do mksparks(e) end
				if e.h<=0 then
					if e.boss then
						local mg=e.typ=="mega"
						for i=1,mg and 6 or 3 do
							add(explosions,{x=e.x+rnd(e.sz*8),y=e.y+rnd(e.sz*8),r=12+flr(rnd(mg and 10 or 6)),typ="boss"})
						end
						if mg then
							on_kill(e,50,true,true)
							boss,boss_warn,state,enemies,bullets,shake=nil,45,"win",{},{},10
							music(-1)
							psfx(11,3,5)
							return
						end
						if e.typ=="tank" then add(corpses,{x=e.x,y=e.y,sp=68,id="enemy",t=90}) end
						mkdrop(e.x-6,e.y+4,"hp") mkdrop(e.x+10,e.y+4,"pwr")
						on_kill(e,e.typ=="tank" and 10 or 15,true,true)
						shake,boss=max(shake,6),nil
					else
						mkexplosions(e)
						local j=e.typ=="jipe"
						add(corpses,{x=e.x,y=e.y,sp=j and 68 or 11,id="enemy",t=90})
						on_kill(e,j and 2 or 1,j)
						ekilled+=1
					end
					del(enemies,e) alive=false break
				end
			end
		end
		if alive then
			if e.typ=="tank" then update_tank(e)
			elseif e.typ=="heli" then update_heli(e)
			elseif e.typ=="mega" then update_mega(e)
			else
				if e.tsk=="fire" then
					if t%f_rate==0 and p.h>0 then
						fire(e)
						psfx(4,3,1)
					end
					e.ft-=1
					if e.ft<=0 then
						e.tsk,e.ft="walk",60
						if rnd()<0.5 then e.dx,e.dy=rnd(dir),0 else e.dx,e.dy=0,rnd(dir) end
					end
				end
				local hox=e.typ=="jipe" and 4 or 0
				if hit(e.x+e.dx+hox,e.y+hox,7,7) then e.dx,e.dy=0,rnd(dir) end
				if hit(e.x+hox,e.y+e.dy+hox,7,7) then e.dx,e.dy=rnd(dir),0 end
				set_edir(e)
				if p.h>0 and e.tsk=="walk" and has_los(e.x,e.y,p.x,p.y) then
					if e.dx!=0 and abs(e.x-p.x)<7 then e.tsk,e.dx,e.dy="fire",0,e.y>p.y and -1 or 1
					elseif e.dx==0 and abs(e.y-p.y)<7 then e.tsk,e.dx,e.dy="fire",e.x>p.x and -1 or 1,0 end
					set_edir(e)
				end
				if e.tsk=="walk" then
					e.x+=e.dx e.y+=e.dy
					if e.typ=="jipe" then mkdust(e) end
				end
				if e.x>150 or e.x<-24 or e.y>150 or e.y<-24 then del(enemies,e) end
			end
		end
	end
end

function drenemies(air)
	for e in all(enemies) do
		if (e.typ=="heli")==air then aniwalk(e,true,e.flash>0 and t%2==0,air and sin(t/25)*1.5 or 0) end
	end
end

function aniwalk(p,ie,fl,oy)
	local sz,s=p.sz or 1,p.sp
	oy=oy or 0
	if (p.typ=="sdr" or p.id=="player") and (p.dx!=0 or p.dy!=0) and t%8<4 and p.tsk=="walk" then s+=sz end
	if fl then pal_all(7)
	else
		spr_out(s,p.x,p.y+oy,sz,p.dirx,p.diry)
		if ie and p.typ=="sdr" then pal(11,8) end
	end
	spr(s,p.x,p.y+oy,sz,sz,p.dirx,p.diry) pal()
end

function on_kill(o,pts,hv,nd)
	local g=pts*combo
	score=score>32767-g and 32767 or score+g
	if score>hiscore then hiscore=score dset(0,hiscore) end
	add_ftxt(o.x,o.y,"+"..fmt_pts(g),combo>=3 and 10 or 7)
	combo,combo_t,shake=min(combo+1,8),100,max(shake,hv and 3 or 1)
	if not nd and rnd()<(hv and 0.45 or 0.15) then mkdrop(o.x,o.y) end
end

function mkdrop(x,y,ft)
	local ty=ft or ((p.h<p.max_h*0.6 and rnd()<0.6) and "hp" or "pwr")
	add(drops,{x=mid(4,x,116),y=mid(4,y,116),typ=ty,sp=ty=="hp" and 32 or 33,t=240,bw=7,sz=1})
end

function updrops()
	for d in all(drops) do
		d.t-=1
		if p.h>0 and coll(p,d) then
			if d.typ=="hp" then p.h=min(p.h+3,p.max_h) add_ftxt(d.x,d.y,"+hp",11)
			else
				pwr_lvl,pwr_t=pwr_t>0 and 2 or 1,300
				add_ftxt(d.x,d.y,pwr_lvl>1 and "triple!" or "rapid!",pwr_lvl>1 and 9 or 10)
			end
			sfx"2"
			del(drops,d)
		elseif d.t<0 then del(drops,d) end
	end
end

function add_ftxt(x,y,txt,c)
	add(ftxt,{x=mid(4,x,124-#txt*4),y=mid(10,y,118),txt=txt,c=c,t=24,dy=-0.4,dx=0})
end

function mkexplosions(p)
	local ct=p.sz*4
	psfx(3,3,2)
	add(explosions,{x=p.x+ct,y=p.y+ct,r=p.sz>1 and 14 or 10,typ=p.typ})
end

function mksparks(p)
	local rx,ry,c=p.sz*4,p.sz*4,8
	if p.typ=="bull" then
		c=13
		if p.dx==0 then ry=p.dy+4 else rx=p.dx+4 end
	end
	add(sparks,{x=p.x+rx,y=p.y+ry,c=c,dx=rnd(2)-1,dy=rnd(2)-1,t=10})
end

function upcorpses()
	for cr in all(corpses) do
		cr.t-=1
		local j=cr.sp==68
		if j then mkfumes(cr)
		elseif cr.t==60 then cr.sp=12
		elseif cr.t==30 then cr.sp=13 end
		if cr.t<0 then
			local o=j and 8 or 4
			local cx,cy=flr((cr.x+o)/8),flr((cr.y+o)/8)
			if cx>=0 and cx<16 and cy>=0 and cy<16 and fget(mget(cx,cy))==0 then mset(cx,cy,j and 70 or 14) end
			if cr.id=="player" then state="over" end
			del(corpses,cr)
		end
	end
end

function mkdust(e)
	if e.typ=="mega" then
		add(dust,{x=e.x+6,y=e.y,r=5}) add(dust,{x=e.x+25,y=e.y,r=5})
		return
	end
	local dx,dy=7,-3
	if (e.sp==64 or e.sp==46) and e.diry then dx,dy=7,18
	elseif e.sp==66 or e.sp==96 then dx,dy=e.dirx and 18 or -3,7 end
	add(dust,{x=e.x+dx,y=e.y+dy,r=5})
end

function mkfumes(p)
	add(fumes,{x=p.x+rnd((p.sz or 2)*7)+2,y=p.y+8,t=10,dy=-1})
end

function drhud()
	local hh,eh=127*(max(0,p.h)/p.max_h),127*min(ekilled/maxenemy,1)
	for i=0,1 do
		line(i,0,i,127,0) line(126+i,0,126+i,127,0)
		if hh>0 then line(i,127,i,127-hh,8) end
		if eh>0 then line(126+i,127,126+i,127-eh,11) end
	end
	local ht="lv"..level.." "..fmt_pts(score)
	drbar(3,2,#ht*4+3,9) print(ht,5,4,7)
	if combo>1 then
		local ct="x"..combo
		drbar(3,12,#ct*4+3,9) print(ct,5,14,10)
	end
	if pwr_t>0 then
		local bw,pc=36*(pwr_t/300),(pwr_lvl>=2 and t%6<3) and 9 or 10
		drbar(74,2,50,9) print(pwr_lvl>=2 and "3x" or "rf",77,4,pc)
		rectfill(86,5,121,7,0)
		if bw>=1 then rectfill(86,5,85+bw,7,pc) end
	end
	if boss_warn>0 and t%12<8 then
		local gt=get_boss_type()
		local wt=gt=="mega" and "final boss!" or "warning: "..gt.."!"
		drbarc(26,#wt*4+5,wt,t%6<3 and 8 or 10)
	end
	if boss then
		drbar(14,114,100,10) print(boss.typ,17,116,7)
		rectfill(36,117,110,121,0)
		local bw=75*(max(0,boss.h)/boss.max_h)
		if bw>=1 then rectfill(36,117,35+bw,121,(boss.h<boss.max_h*0.5 and t%4<2) and 10 or 8) end
	end
end

function mkmap(mx,my)
	mx*=16 my*=16
	for cy=0,15 do for cx=0,15 do mset(mx+cx,my+cy,29) end end
	local tmp,mc=split"120,0,0,8,8,8,16,8,24,8",split"28,71,20,0,0,0,0,0,26,27,30,31,0,0,0,29"
	for cx=0,8,8 do for cy=0,8,8 do
		local i=flr(rnd(5))*2+1
		for y=0,7 do for x=0,7 do
			local t=mc[sget(tmp[i]+x,tmp[i+1]+y)+1]
			if t>0 then mset(mx+cx+x,my+cy+y,t) end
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
	if t%8<4 then pal(11,8) pal(6,9) end
	palt(15,true)
	local s=3*sin(t/60)
	if exit_dir=="up" then spr(44,60,10+s)
	elseif exit_dir=="down" then spr(44,60,110+s,1,1,false,true)
	elseif exit_dir=="left" then spr(45,10+s,60,1,1,true,false)
	else spr(45,110+s,60) end
	palt() pal()
end

function start_transition(dir)
	state,trans_dir,trans_off,p_start_x,p_start_y,p.tsk="transition",dir,0,p.x,p.y,"walk"
	local k=dir=="up" and 1 or dir=="down" and 2 or dir=="left" and 3 or 4
	p.sp,p.dx,p.dy=unpack(split(split"1|0|-1,5|0|1,3|-1|0,7|1|0"[k],"|"))
	old_towers,old_corpses,old_drops=towers,corpses,drops
	towers,corpses,drops,bullets,smoke,enemies,explosions,sparks,dust,fumes={},{},{},{},{},{},{},{},{},{}
	boss,boss_spawned,boss_warn=nil,false,0
	mkmap(1,0) corrmap(16,0)
	p_end_x,p_end_y=find_safe_pos(dir,p.x,p.y)
	mktower(16)
end

function is_tile_safe(mx,my)
	local sp=mget(mx,my)
	return not fget(sp,0) and sp!=88
end

function find_safe_pos(dir,px,py)
	local v=dir=="up" or dir=="down"
	local fx,bs=v and (dir=="up" and 14 or 1) or (dir=="left" and 14 or 1),flr((v and px or py)/8)
	for off=0,15 do
		for sgn=-1,1,2 do
			local c=bs+off*sgn
			if c>=1 and c<=14 then
				local tx,ty=v and c or fx,v and fx or c
				if is_tile_safe(16+tx,ty) then return tx*8,ty*8 end
			end
		end
	end
	local fc=mid(1,bs,14)
	local tx,ty=v and fc or fx,v and fx or fc
	mset(16+tx,ty,29)
	return tx*8,ty*8
end

function update_transition()
	trans_off+=4
	for f in all(ftxt) do f.y-=0.4 f.t-=1 if f.t<0 then del(ftxt,f) end end
	local pr=min(trans_off/128,1)
	p.x,p.y=p_start_x+(p_end_x-p_start_x)*pr,p_start_y+(p_end_y-p_start_y)*pr
	if trans_off>=128 then
		for y=0,15 do for x=0,15 do mset(x,y,mget(x+16,y)) end end
		if had_towers and #old_towers==0 then
			score=score>32764 and 32767 or score+3
			if score>hiscore then hiscore=score dset(0,hiscore) end
			add_ftxt(p_end_x,p_end_y-8,"clear!+"..fmt_pts(3),10)
			sfx"8"
		end
		if p.h<p.max_h then p.h=min(p.h+1,p.max_h) add_ftxt(p_end_x,p_end_y,"+1 hp",11) end
		old_towers,old_corpses,old_drops,had_towers,ekilled,level,maxenemy={},{},{},#towers>0,0,level+1,maxenemy+2
		p.x,p.y,p.dx,p.dy,state=p_end_x,p_end_y,0,0,"game"
	end
end

function draw_transition()
	local o=trans_off
	local ox,oy,nx,ny=0,0,0,0
	if trans_dir=="up" then oy,ny=o,o-128
	elseif trans_dir=="down" then oy,ny=-o,128-o
	elseif trans_dir=="left" then ox,nx=o,o-128
	else ox,nx=-o,128-o end
	apply_biome_pal(level) map(0,0,ox,oy,16,16) pal()
	apply_biome_pal(level+1) map(16,0,nx,ny,16,16) pal()
	for tw in all(old_towers) do spr(tw.sp+tw.ta,tw.x+ox,tw.y+oy) end
	for d in all(old_drops) do spr(d.sp,d.x+ox,d.y+oy) end
	for cr in all(old_corpses) do
		local sz=cr.sp==68 and 2 or 1
		spr(cr.sp,cr.x+ox,cr.y+oy,sz,sz)
	end
	for tw in all(towers) do spr(tw.sp+tw.ta,tw.x+nx,tw.y+ny) end
	if p.h>0 then aniwalk(p,false,p.inv and t%4<2) end
end

function fmt_pts(v) return v==0 and "0" or v.."00" end
function distance(x1,y1,x2,y2) local dx,dy=min(160,abs(x2-x1)),y2-y1 return sqrt(dx*dx+dy*dy) end
function hit(x,y,w,h)
	for i=x,x+w,w do
		if fget(mget(i/8,y/8),0) or fget(mget(i/8,(y+h)/8),0) then return true end
	end
end
function coll(a,b)
	local ax,ay,bx,by=a.x+(a.bx or 0),a.y+(a.bx or 0),b.x+(b.bx or 0),b.y+(b.bx or 0)
	return ax<=bx+b.bw and bx<=ax+a.bw and ay<=by+b.bw and by<=ay+a.bw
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
2222222200222200fff44fff166666611666666116666661166666611666666116666661166666611666666100000000ff7bb7fffff6b7ff0000088888000000
27777772022aa2006ff44fff616666166166661661666616616666166166661661666616616666166166661600000000f7bbbb7fffff6b7f0001888888810000
2778877202222200fff44fff6668866666658866666556666665566666655666666556666665566666885666000000007b6bb6b7766666b70011888888811000
27888872022aa200fff44ffa665885666658886666558866665585666658856666585566668855666688856600087000b66bb66b6bbbbbbb0011882228811000
2788887202222200fff44fff6658856666558566665588666658886666588566668885666688556666585566000e80006f6bb6f66bbbbbbb0011822222811000
27788772022aa200fff44fff666556666665566666655666666588666668866666885666666556666665566600000000ff6bb6ff766666b70011822222811000
2777777202222200ff4444ff616666166166661661666616616666166166661661666616616666166166661600000000ff6bb6ffffff6b7f0011822222811000
2222222202222200f445544f166666611666666116666661166666611666666116666661166666611666666100000000ff7667fffff6b7ff0011882228811000
aaaaaaa000aa10000aa00a0a10000000000000000000000000000000000000000000000000000000000000000000000000000000000000000011888288811000
11a111100aaa100000aa1a0a100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000118dd2dd811000
01a100000aaa100000aa1aaa1aa1aa100000000000000000000000000000000000000000000000000000000000000000000000000000000000118d626d811000
01a10aa10a111000aaa10a1a1aa1aa100000000000000000000000000000000000000000000000000000000000000000000000000000000000118dd2dd811000
01a10aa10a1000001110000001111110000000000000000000000000000000000000000000000000000000000000000000000000000000000001888288810000
000001110000000000aaa0aa10000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002255255220000
00aaa00000000000001a10a110aa0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000200000000
0aa0000000000000001a10aa10a10000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000200000000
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
fafffffffafffffffafffffffaffffffff0000000000000000000000000000fffafffffffa000000000000fffafffffffafffffffafffffffafffffffaffffff
ffafffffffafffffffafffffffafffff60aaaaaaaaaaaaaaaaaaaaaaaaaaaa0fffaffffff0aaaaaaaa11110fffafffffffafffffffafffffffafffffffafffff
ffffffffffffffffffffffffafffffffa0aaaaaaaaaaaaaaaaaaaaaaaaaaaa0fafffffffa0aaaaaaaa11110fafffffffffffffffafffffffafffffffafffffff
fffafffffffafffffffafffffafffffff0aaaaaaaaaaaaaaaaaaaaaaaaaaaa0ffafffffff0aaaaaaaa11110ffafffffffffafffffafffffffafffffffaffffff
ffafffffffafffffffaffffffffffafff0aaaaaaaaaaaaaaaaaaaaaaaaaaaa0ffffffa0000aaaaaaaa11110ffffffaffffaffffffffffafffffffafffffffaff
faffaffafaffaffafaffaffaffafffaff011111111aaaa11111111111111110fffaff0aaaaaaaaaaaa11110fffafffaffaffaffaffafffafffafffafffafffaf
affff9faaffff9faaffff9fafffffffff011111111aaaa11111111111111110ffffff0aaaaaaaaaaaa11110fffffffffaffff9faffffffffffffffffffffffff
ffffffffffffffffffffffffffaffffff011111111aaaa11111111111111110fffaff0aaaaaaaaaaaa11110fffafffffffffffffffafffffffafffffffafffff
ffffffafffffffafffffffaffafffffff011111111aaaa11111111111111110ffafff0aaaaaaaaaaaa11110ffaffffffffffffaffafffffffafffffffaffffff
6fffffff6fffffff6fffffffffafffffff00001111aaaa11110000000000000fffaff0aaaaaaaaaaaa11110fffafffff6fffffffffafffffffafffffffafffff
afffffffafffffffafffffffafffffffaffff01111aaaa11110fffffafffffffaffff0aaaaaaaaaaaa11110fafffffffffffffffffffafffafffffffafffffff
fafffffffafffffffafffffffafffffffafff01111aaaa11110ffffffafffffffafff0aaaaaaaaaaaa11110ffafffffffffafffffffffffffafffffffaffffff
fffffafffffffafffffffafffffffafffffff01111aaaa11110ffa000000000000fff0aaaaaaaaaaaa11110ffffffaffffafffffffffff6ffffffafffffffaff
ffafffafffafffafffafffafffafffafffaff01111aaaa11110ff0aaaaaaaa11110ff0aaaa1111111111110fffafffaffaffaffaafff9f6fffafffafffafffaf
fffffffffffffffffffffffffffffffffffff01111aaaa11110ff0aaaaaaaa11110ff0aaaa1111111111110fffffffffaffff9faaff94fffffffffffffffffff
ffafffffffafffffffafffffffafffffffaff01111aaaa11110ff0aaaaaaaa11110ff0aaaa1111111111110fffafffffffffffffaff4ffffffafffffffafffff
fafffffffafffffffafffffffafffffffafff01111aaaa11110ff0aaaaaaaa11110ff0aaaa1111111111110ffaffffffffffffaffffffffffafffffffaffffff
ffafffffffafffffffafffffffafffffffaff01111aaaa11110ff0aaaaaaaa11110ff0aaaa1111000000000fffafffff6fffffffffffffffffafffffffafffff
afffffffafffffffafffffffaffffffffdd1d01111aaaa111101d0aaaaaaaa11110ff0aaaa11110fafffffffffffffffffffffffafffffffafffffffafffffff
fafffffffafffffffafffffffaffffff1dd1101111aaaa11110110aaaaaaaa11110ff0aaaa11110ffafffffffffafffffffafffffafffffffafffffffaffffff
fffffafffffffafffffffafffffffaff1111501111aaaa11110150aaaaaaaa11110ff0aaaa11110ffffffaffffafffffffaffffffffffafffffffafffffffaff
ffafffafffafffafffafffafffafffafd1155100000000000005501111111111110fff000000000fffafffaffaffaffafaffaffaffafffafffafffafffafffaf
ffffffffffffffffffffffffffffffffdd155115511555555111501111111111110fffffffffffffffffffffaffff9faaffff9faffffffffffffffffffffffff
ffafffffffafffffffafffffffafffffdd155555555511115115501111111111110fffffffafffffffafffffffffffffffffffffffafffffffafffffffafffff
fafffffffafffffffafffffffaffffff11151155110000000000001111111111110ffffffafffffffaffffffffffffafffffffaffafffffffafffffffaffffff
ffafffffffafffffffafffffffafffff1155555510aaaaaaaaaaaa0000000000000fffffffafffffffafffff6fffffff6fffffffffafffffffafffffffafffff
afffffffafffffffafffffffaffffffff511511d10aaaaaaaaaaaa0fffffffffafffffffafffffffaffffffffffffffffffff999999fffffafffffffafffffff
fafffffffafffffffafffffffafffffff51151dd60aaaaaaaaaaaa0ffffafffffafffffffafffffffafffffffffaffffffff95444459fffffafffffffaffffff
fffffafffffffafffffffafffffffafff555510000aaaaaaaaaaaa0fffaffffffffffafffffffafffffffaffffaffffffff9445555449ffffffffafffffffaff
ffafffafffafffafffafffafffafffaff11150aaaaaaaa000000000ffaffaffaffafffafffafffafffafffaffaffaffaff945555555549ffffafffafffafffaf
fffffffffffffffffffffffffffffffff11550aaaaaaaa06dd15511faffff9faffffffffffffffffffffffffaffff9faff945555555549ffffffffffffffffff
ffafffffffafffffffafffffffaffffff55510aaaaaaaa06dd15555fffffffffffafffffffafffffffaffffffffffffff94555555555549fffafffffffafffff
fafffffffafffffffafffffffafffffff55510aaaaaaaa06d115110000ffff00000000fffafffffffaffffffffffffaff94555d55555449ffafffffffaffffff
ffafffffffafffffffafffffffaffffff55550aaaaaaaa01115550aaaa0ff0aaaa11110fffafffffffafffff6ffffffff94555555555449fffafffffffafffff
afffffffafffffffafffffffffffffffd15110aaaaaaaa01555550aaaa0ff0aaaa11110faffffffffffffffffffffffff94555555555449fffffffffafffffff
fafffffffafffffffafffffffffaffffd15110aaaaaaaa01551150aaaa0ff0aaaa11110ffafffffffffafffffffafffff9455555d555549ffffafffffaffffff
fffffafffffffafffffffaffffafffff115550aaaaaaaa00000000aaaa0ff0aaaa11110ffffffaffffafffffffaffffff99455555555499fffaffffffffffaff
ffafffafffafffafffafffaffaffaffad115110000aaaaaaaa1111aaaa0ff0aaaa11110fffafffaffaffaffafaffaffaff944455555549fffaffaffaffafffaf
ffffffffffffffffffffffffaffff9fadd15555550aaaaaaaa1111aaaa0ff0aaaa11110fffffffffaffff9faaffff9faff994455554499ffaffff9faffffffff
ffafffffffafffffffafffffffffffffdd15111150aaaaaaaa1111aaaa0ff0aaaa11110fffaffffffffffffffffffffffff9954444599fffffffffffffafffff
fafffffffafffffffaffffffffffffaf11111dd150aaaaaaaa1111aaaa0000aaaa1111000000000000000000000000affffff999999fffffffffffaffaffffff
ffafffffffafffffffafffff6ffffffff1dd1dddf0aaaaaaaa1111aaaaaaaaaaaa1111aaaaaaaa1111aaaaaaaa11110fffffffffffffffff6fffffffffafffff
afffffffffffffffafffffffafffffffffffffffa0aaaaaaaa1111aaaaaaaaaaaa1111aaaaaaaa1111aaaaaaaa11110fafffffffffffffffffffffffffffffff
fafffffffffffffffafffffffafffffffffafffff0aaaaaaaa1111aaaaaaaaaaaa1111aaaaaaaa1111aaaaaaaa11110ffafffffffffafffffffafffffffaffff
fffffafffffffffffffffafffffffaffff00000000aaaaaaaa1111aaaaaaaaaaaa1111aaaaaaaa1111aaaaaaaa11110ffffffaffffafffffffafffffffafffff
ffafffaffffbfbffffafffafffafffaff0aaaaaaaaaaaa11110000aaaa1111aaaa1111aaaaaaaa1111aaaaaaaa11110fffafffaffaffaffafaffaffafaffaffa
fffffffffff535ffffffffffffffffffa0aaaaaaaaaaaa11110ff0aaaa1111aaaa1111aaaaaaaa1111aaaaaaaa11110fffffffffaffff9faaffff9faaffff9fa
ffafffffafff5fffffafffffffaffffff0aaaaaaaaaaaa11110ff0aaaa1111aaaa1111aaaaaaaa1111aaaaaaaa11110fffafffffffffffffffffffffffffffff
fafffffffffffff6fafffffffafffffff0aaaaaaaaaaaa11110ff0aaaa1111aaaa1111aaaaaaaa1111aaaaaaaa11110ffaffffffffffffafffffffafffffffaf
ffaffffffffffff6ffafffffffafffff6011111111111100000fff00000000000000001111111111111111111111110fffafffff6fffffff6fffffff6fffffff
ffffffffafffffffafffffffafffffffa01111111111110fafffffffafffffffaffff01111111111111111111111110fafffffffffffffffafffffffafffffff
fffafffffafffffffafffffffafffffff01111111111110ffafffffffafffffffafff01111111111111111111111110ffafffffffffafffffafffffffaffffff
ffaffffffffffafffffffafffffffafff011111111111100000000ffff0000000000001111111111111111111111110ffffffaffffaffffffffffafffffffaff
faffaffaffafffafffafffafffafffafff00000000aaaaaaaaaaaa0ff0aaaaaaaa11110000000000000000000000000fffafffaffaffaffaffafffafffafffaf
affff9faffffffffffffffffffffffffffffffffa0aaaaaaaaaaaa0ff0aaaaaaaa11110ffffffffffffffffffff535ffffffffffaffff9faffffffffffffffff
ffffffffffafffffffafffffffafffffffaffffff0aaaaaaaaaaaa0ff0aaaaaaaa11110fffafffffffafffffafff5fffffafffffffffffffffafffffffafffff
ffffffaffafffffffafffffffafffffffafffffff0aaaaaaaaaaaa0ff0aaaaaaaa11110ffa00000000fffffffffffff6faffffffffffffaffafffffffaffffff
6fffffffffafffffffafffffffafffffffafffff601111aaaa11110ff0aaaa111111110ff0aaaaaaaa0ffffffffffff6ffafffff6fffffffffafffffffafffff
ffffafffffffffffffffffffafffffffafffffffa01111aaaa11110fa0aaaa111111110fa0aaaaaaaa0fffffafffffffafffffffafffffffffffffffffffffff
fffffffffffafffffffafffffafffffffafffffff01111aaaa11110ff0aaaa111111110ff0aaaaaaaa0ffffffafffffffafffffffafffffffffafffffffaffff
ffffff6fffafffffffaffffffffffafffffffafff01111aaaa11110ff0aaaa111111110ff0aaaaaaaa0ffafffffffafffffffafffffffaffffafffffffafffff
afff9f6ffaffaffafaffaffaffafffafffafffaff01111aaaa11110ff0aaaaaaaa11110ff0aaaa11110fffafffafffafffafffafffafffaffaffaffafaffaffa
aff94fffaffff9faaffff9fafffffffffffffffff01111aaaa11110ff0aaaaaaaa11110ff0aaaa11110fffffffffffffffffffffffffffffaffff9faaffff9fa
aff4ffffffffffffffffffffffafffffffaffffff01111aaaa11110ff0aaaaaaaa11110ff0aaaa11110fffffffafffffffafffffffafffffffffffffffffffff
ffffffffffffffafffffffaffafffffffafffffff01111aaaa11110ff0aaaaaaaa11110ff0aaaa11110ffffffafffffffafffffffaffffffffffffafffffffaf
ffffffff6fffffff6fffffffffafffffffafffffff0000000000000fff0000000000000fff000000000fffffffafffffffafffffffafffff6fffffff6fffffff
ffffffffffffffffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffffffffafffffffafffffffffffafffffffffffafffffff
fffafffffffafffffffafffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffffffffafffffffafffffffffffffffffafffffaffffff
ffafffffffafffffffaffffffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffffffffafffffffaffffffff6fffaffffffffffaff
faffaffafaffaffafaffaffaffafffafffafffafffafffafffafffafffafffafffafffafffafffaffffbfbffffafffafffafffafafff9f6ffaffaffaffafffaf
affff9faaffff9faaffff9faffffff555555555555555555555555555555555555555555555555555555555555555555555fffffaff94fffaffff9faffffffff
ffffffffffffffffffffffffffaff51111111111111111111111111111111111111111111111111111111111111111111115ffffaff4ffffffffffffffafffff
ffffffafffffffafffffffaffaff5117771777177711771177111111777771111117771177111111771777177717771777115fffffffffffffffffaffaffffff
6fffffff6fffffff6fffffffffaf51171717171711171117111111177111771111117117171111171111711717171711711150ffffffffff6fffffffffafffff
afffffffafffffffafffffffafff51177717711771177717771111177171771111117117171111177711711777177111711150ffffffffffafffffffafffffff
fafffffffafffffffafffffffaff51171117171711111711171111177111771111117117171111111711711717171711711150fffffafffffafffffffaffffff
fffffafffffffafffffffaffffff51171117171777177117711111117777711111117117711111177111711717171711711150ffffaffffffffffafffffffaff
ffafffafffafffafffafffafffaff5111111111111111111111111111111111111111111111111111111111111111111111500fafaffaffaffafffafffafffaf
ffffffffffffffffffffffffffffff555555555555555555555555555555555555555555555555555555555555555555555009faaffff9faffffffffffffffff
ffafffffffafffffffafffffffaffff000000000000000000000000000000000000000000000000000000000000000000000ffffffffffffffafffffffafffff
fafffffffafffffffafffffffaffffff1115115511111dd15555151dfafffffffafffffffafffffffafffffffaffffffffffffafffffffaffafffffffaffffff
ffafffffffafffffffafffffffafffff115555551ddd1ddd55555511ffafffffffafffffffafffffffafffffffafffff6fffffff6fffffffffafffffffafffff
afffffffafffffffafffffffaf55555555555555555555555555555555555555555555555555555555555555555555555555555fafffffffafffffffafffffff
fafffffffafffffffafffffff5111111111111111111111111111111111111111111111111111111111111111111111111111115fafffffffafffffffaffffff
fffffafffffffafffffffaff511111777771111111771717117711771777111111777771111111771777177717771777177711115ffffafffffffafffffffaff
ffafffafffafffafffafffaf5111177171771111171117171717171711711111177111771111171111711717171717111711111150afffafffafffafffafffaf
ffffffffffffffffffffffff5111177717771111177717771717171711711111177171771111177711711771177717711771111150ffffffffffffffffffffff
ffafffffffafffffffafffff5111177171771111111717171717171711711111177111771111111711711717171717111711111150afffffffafffffffafffff
fafffffffafffffffaffffff5111117777711111177117171771177111711111117777711111177111711717171717111777111150fffffffafffffffaffffff
ffafffffffafffffffaffffff511111111111111111111111111111111111111111111111111111111111111111111111111111500afffffffafffffffafffff
afffffffaffffffffbfbfbbfff5555555555555555555555555555555555555555555555555555555555555555555555555555500fffffffffffffffafffffff
fafffffffafffffffbf3bbfffff00000000000000000000000000000000000000000000000000000000000000000000000000000fafffffffffffffffaffffff
fffffafffffffafffbb3b33bffffffff1155555111115555555551ddfffffafffffffaffffafffffffaffffffff9445555449ffffffffafffffffffffffffaff
ffafffafffafffafff3b9bfffffbfbffd115115555555115511551ddffafffafffafffaffaffaffafaffaffaff945555555549ffffafffaffffbfbffffafffaf
fffffffffffffffffff499fffff535ffdd155555511151155555555555555555555555555555555555fff9faff945555555549fffffffffffff535ffffffffff
ffafffffffaffffffff44fffafff5fffdd1511115115555111111111111111111111111111111111115ffffff94555555555549fffafffffafff5fffffafffff
fafffffffafffffffff44ffffffffff611111dd15555151a1a1aaa11111aaa1aa11a1a1aaa1aaa1aaa15ffaff94555d55555449ffafffffffffffff6faffffff
ffafffffffaffffffff44ffffffffff6f1dd1dddfffff51a1a11a111a1111a11a11a1a1a1a1a1a1a1a150ffff94555555555449fffaffffffffffff6ffafffff
affffffffffffffffff44fffafffffffafffffffaffff51aaa11a111111aaa11a11aaa1a1a1a1a1a1a150ffff94555555555449fafffffffafffffffafffffff
faffffffffffffff6ff44ffffafffffffafffffffafff51a1a11a111a11a1111a1111a1a1a1a1a1a1a150ffff9455555d555549ffafffffffafffffffaffffff
fffffafffffffffffff44ffffffffafffffffafffffff51a1a1aaa11111aaa1aaa111a1aaa1aaa1aaa150ffff99455555555499ffffffafffffffafffffffaff
ffafffaffffbfbfffff44ffaffafffafffafffafffafff511111111111111111111111111111111111500ffaff944455555549ffffafffafffafffafffafffaf
fffffffffff535fffff44ffffffffffffffffffffffffff5555555555555555555555555555555555500f9faff994455554499ffffffffffffffffffffffffff
ffafffffafff5ffffff44fffffafffffffafffffffafffff00000000000000000000000000000000000ffffffff9954444599fffffafffffffafffffffafffff
fafffffffffffff6ff4444fffafffffffafffffffafffffffaffffffffffffaffafffffffaffffffffffffaffffff999999ffffffafffffffafffffffaffffff
ffaffffffffffff6f445544fffafffffffafffffffafffffffafffff6fffffffffafffffffafffff6fffffffffffffffffffffffffafffffffafffffffafffff
afffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffffffffffffffffaffffffffbfbfbbfafffffffafffffffafffffff
fafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffafffffffafffffafffffffbf3bbfffafffffffafffffffaffffff
fffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffafffffffaffffffffffafffbb3b33bfffffafffffffafffffffaff
ffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffafffaffaffaffafaffaffaffafffafff3b9bffffafffafffafffafffafffaf
ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffaffff9faaffff9fafffffffffff499ffffffffffffffffffffffffff
ffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffffffffffffffffffaffffffff44fffffafffffffafffffffafffff
fafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffaffffffffffffafffffffaffafffffffff44ffffafffffffafffffffaffffff
ffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffffffafffff6fffffff6fffffffffaffffffff44fffffafffffffafffffffafffff
afffffffafffffffafffffffffffffffffffffffafffffffafffffffffffafffafffffffffffffffafffffffaffffffffff44fffafffffffafffffffafffffff
fafffffffafffffffafffffffffafffffffafffffafffffffafffffffffffffffafffffffffafffffafffffffaffffff6ff44ffffafffffffafffffffaffffff
fffffafffffffafffffffaffffafffffffaffffffffffafffffffaffffffff6ffffffaffffaffffffffffafffffffafffff44ffffffffafffffffafffffffaff
ffafffafffafffafffafffaffaffaffafaffaffaffafffafffafffafafff9f6fffafffaffaffaffaffafffafffafffaffff44ffaffafffafffafffafffafffaf
ffffffffffffffffffffffffaffff9faaffff9faffffffffffffffffaff94fffffffffffaffff9fafffffffffffffffffff44fffffffffffffffffffffffffff
ffafffffffafffffffafffffffffffffffffffffffafffffffafffffaff4ffffffafffffffffffffffafffffffaffffffff44fffffafffffffafffffffafffff
fafffffffafffffffaffffffffffffafffffffaffafffffffafffffffffffffffaffffffffffffaffafffffffaffffffff4444fffafffffffafffffffaffffff
ffafffffffafffffffafffff6fffffff6fffffffffafffffffafffffffffffffffafffff6fffffffffafffffffaffffff445544fffafffffffafffffffafffff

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
011800003f25518d0018d000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000000000000000000000000000000000000000000000000000000000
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

