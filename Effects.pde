// Particle kinds share one bounded list. Every particle expires in under 1.4 s of
// elapsed time, so a stalled frame clears them instead of leaving debris behind.
final int PARTICLE_CHIP=0,PARTICLE_SPARKLE=1,PARTICLE_DUST=2,PARTICLE_CONFETTI=3,PARTICLE_CRUMB=4,PARTICLE_HEART=5;
final int PARTICLE_CAP=220;
final int[] CONFETTI_INKS={0xffffcf53,0xffda6555,0xff75a248,0xff6fb7d8,0xfffff3d4,0xffc08e3a};
class GameParticle {
  float x,y,vx,vy,life=1,decay=.8,size,rot,spin,drag=.6,gravity=180;int ink,kind=PARTICLE_CHIP;
  GameParticle(float px,float py,int c){
    x=px;y=py;ink=c;vx=random(-150,150);vy=random(-190,30);
    size=3+4*vfxAmount;rot=random(TWO_PI);spin=random(-7,7);
  }
}
ArrayList<GameParticle> particles=new ArrayList<GameParticle>();
// Count scales with the VFX slider exactly as before: round(count * vfxAmount).
void burst(float x,float y,int count,int ink){
  int total=round(count*vfxAmount);
  for(int i=0;i<total&&particles.size()<PARTICLE_CAP;i++){
    GameParticle p=new GameParticle(x,y,ink);
    // Gold bursts read as sparkle: every third particle is a four-point glint.
    if(ink==GOLD&&i%3==0){p.kind=PARTICLE_SPARKLE;p.size=7+7*vfxAmount;p.decay=1.05;p.gravity=60;p.vx*=.7;p.vy=random(-170,-20);}
    else p.size=3+5*vfxAmount*random(.6,1.2);
    particles.add(p);
  }
}
// Soft puffs where something lands.
void dustPuff(float x,float y,int count){
  int total=round(count*vfxAmount);
  for(int i=0;i<total&&particles.size()<PARTICLE_CAP;i++){
    GameParticle p=new GameParticle(x+random(-18,18),y+random(-4,6),0xffe8dcc7);
    p.kind=PARTICLE_DUST;p.vx=random(-90,90);p.vy=random(-60,-8);p.gravity=-20;p.drag=2.6;
    p.size=10+12*random(1);p.decay=1.25;particles.add(p);
  }
}
// Falling paper confetti for victories.
void confetti(float x,float y,int count,float spread){
  int total=round(count*vfxAmount);
  for(int i=0;i<total&&particles.size()<PARTICLE_CAP;i++){
    GameParticle p=new GameParticle(x+random(-spread,spread),y+random(-20,20),CONFETTI_INKS[i%CONFETTI_INKS.length]);
    p.kind=PARTICLE_CONFETTI;p.vx=random(-220,220);p.vy=random(-420,-120);p.gravity=520;p.drag=1.4;
    p.size=8+6*random(1);p.decay=.74;p.spin=random(-11,11);particles.add(p);
  }
}
// Little crumbs when the cat eats, or ingredients shake loose.
void crumbs(float x,float y,int count,int ink){
  int total=round(count*vfxAmount);
  for(int i=0;i<total&&particles.size()<PARTICLE_CAP;i++){
    GameParticle p=new GameParticle(x,y,ink);
    p.kind=PARTICLE_CRUMB;p.vx=random(-180,180);p.vy=random(-260,-60);p.gravity=640;p.size=3+3*random(1);p.decay=1.1;particles.add(p);
  }
}
// Rising hearts when the cat is petted or fed.
void heartPuff(float x,float y,int count){
  int total=round(count*vfxAmount);
  for(int i=0;i<total&&particles.size()<PARTICLE_CAP;i++){
    GameParticle p=new GameParticle(x+random(-40,40),y+random(-10,10),i%2==0?0xffff7a8a:0xffffa3b0);
    p.kind=PARTICLE_HEART;p.vx=random(-40,40);p.vy=random(-120,-60);p.gravity=-30;p.drag=1.2;p.size=12+8*random(1);p.decay=.85;p.spin=random(-1.5,1.5);particles.add(p);
  }
}
void drawHeartShape(float x,float y,float s,float rot){
  pushMatrix();translate(x,y);rotate(rot*.3);
  ellipse(-s*.25,-s*.1,s*.56,s*.56);ellipse(s*.25,-s*.1,s*.56,s*.56);triangle(-s*.52,0,s*.52,0,0,s*.55);
  popMatrix();
}
void drawSparkleShape(float x,float y,float r,float rot){
  pushMatrix();translate(x,y);rotate(rot);
  beginShape();
  for(int i=0;i<8;i++){float a=i*QUARTER_PI,len=i%2==0?r:r*.28;vertex(cos(a)*len,sin(a)*len);}
  endShape(CLOSE);popMatrix();
}
void drawEffects(int delta){
  if(vfxAmount<=0){particles.clear();kitchenPops.clear();floatTexts.clear();ringPulses.clear();return;}
  if(screen==CUTSCENE||screen==ENDING_MOVIE||paused||showHelp||kitchenPaused||(screen==LEVEL3_ENTRY&&meal.paused))return;
  pushStyle();noStroke();float dt=max(0,delta)/1000.0;
  drawKitchenPops(delta);
  if(screen==MENU||screen==CUSTOMIZE||screen==OPTIONS||screen==LEVEL_SELECT){
    // Drifting fireflies: warm, slow and deterministic, with a soft halo.
    for(int i=0;i<round(38*vfxAmount);i++){
      float x=(i*137.1+millis()*(.006+.004*vfxAmount))%1280,y=170+(i*91.3)%475+sin(millis()*.0007+i)*18;
      float glow=.5+.5*sin(millis()*.002+i),r=2+3*vfxAmount;
      fill(GOLD,(10+22*glow)*vfxAmount);ellipse(x,y,r*4,r*4);
      fill(GOLD,(25+55*glow)*vfxAmount);ellipse(x,y,r,r);
    }
  }
  for(int i=particles.size()-1;i>=0;i--){
    GameParticle p=particles.get(i);p.life-=dt*p.decay;
    if(p.life<=0){particles.remove(i);continue;}
    float damp=1/(1+p.drag*dt);
    p.vx*=damp;p.vy=p.vy*damp+p.gravity*dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.rot+=p.spin*dt;
    if(p.x<-20||p.x>GAME_WIDTH+20||p.y<-20||p.y>GAME_HEIGHT+20)continue;
    float alpha=255*min(1,p.life*1.6)*vfxAmount;
    if(p.kind==PARTICLE_SPARKLE){
      fill(0xffffffff,alpha*.55);drawSparkleShape(p.x,p.y,p.size*(.4+.6*p.life)*1.35,p.rot);
      fill(p.ink,alpha);drawSparkleShape(p.x,p.y,p.size*(.4+.6*p.life),p.rot);
    }else if(p.kind==PARTICLE_HEART){
      fill(p.ink,alpha);drawHeartShape(p.x,p.y,p.size*(.6+.4*p.life),p.rot);
    }else if(p.kind==PARTICLE_DUST){
      float grow=p.size*(1.6-p.life*.6);fill(p.ink,alpha*.35);ellipse(p.x,p.y,grow,grow*.8);
    }else if(p.kind==PARTICLE_CONFETTI){
      // A flat paper square flips as it tumbles.
      pushMatrix();translate(p.x,p.y);rotate(p.rot);scale(1,max(.08,abs(cos(p.rot*1.7))));
      fill(p.ink,alpha);rect(-p.size/2,-p.size/4,p.size,p.size/2);popMatrix();
    }else{
      float s=p.size*(.45+.55*p.life);
      pushMatrix();translate(p.x,p.y);rotate(p.rot);fill(p.ink,alpha);rect(-s/2,-s/2,s,s,1);popMatrix();
    }
  }
  if(screen==GAME&&model.searching&&model.remainingMs<30000){
    // Low-time vignette: pulse faster as the final seconds approach.
    float urgency=1-model.remainingMs/30000.0,speed=.006+.008*urgency;
    noFill();stroke(0xffda6555,(45+95*(.5+.5*sin(millis()*speed)))*vfxAmount);strokeWeight((8+6*urgency)*vfxAmount);rect(4,4,GAME_WIDTH-8,GAME_HEIGHT-8,12);
  }
  popStyle();
}
class KitchenPop {
  String id;float x,y,age=0;
  KitchenPop(String item,float px,float py){id=item;x=px;y=py;}
}
ArrayList<KitchenPop> kitchenPops=new ArrayList<KitchenPop>();
void kitchenDropPop(String id,float x,float y){
  if(vfxAmount>0&&kitchenPops.size()<8)kitchenPops.add(new KitchenPop(id,x,y));
}
void drawKitchenPops(int delta){
  if(screen!=COOK_GAME){kitchenPops.clear();return;}
  for(int i=kitchenPops.size()-1;i>=0;i--){
    KitchenPop p=kitchenPops.get(i);p.age+=delta;
    if(p.age>=280){kitchenPops.remove(i);continue;}
    // Squash on landing, then shrink away into the work surface.
    float t=p.age/280,squash=1+.22*sin(t*PI)*vfxAmount,size=108*(1-t*.8);
    pushStyle();tint(255,255*(1-t)*vfxAmount);
    drawKitchenObject(p.id,p.x-size*squash/2,p.y-size/(squash*2)-sin(t*PI)*18*vfxAmount,size*squash,size/squash);popStyle();
  }
}
