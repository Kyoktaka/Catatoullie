// Level 1 cat-paw presentation. Logical paw positions (pawX/pawY) still drive every
// hit test and drop; this layer only decides where and how the paws are drawn.
// - Visual positions glide to the logical ones (about 25 ms time constant), so a
//   grab or a rejected drop never teleports the art.
// - A held item swings like a pendulum from the grip and squashes when grabbed.
// - Pads squish on press; resting paws breathe; hovered paws glow.
float[] pawVisX={435,845},pawVisY={515,515},pawVelX=new float[2],pawVelY=new float[2];
boolean pawVisualReady=false;
Spring[] pawPadSquash={new Spring(1,520,22),new Spring(1,520,22)};
Spring heldSwing=new Spring(0,140,9),heldSquash=new Spring(1,420,15);
int lastPawSound=0;

void resetPawVisuals(){
  for(int i=0;i<2;i++){pawVisX[i]=pawX[i];pawVisY[i]=pawY[i];pawVelX[i]=0;pawVelY[i]=0;pawPadSquash[i].snap(1);}
  heldSwing.snap(0);heldSquash.snap(1);pawVisualReady=true;
}
// Advance one paw toward its logical target. Returns nothing; reads pawVisX/Y after.
void followPaw(int i,float targetX,float targetY,float dt){
  if(!liveFrame()||!pawVisualReady||dt>.25){
    pawVisX[i]=targetX;pawVisY[i]=targetY;pawVelX[i]=0;pawVelY[i]=0;
    if(i==1)pawVisualReady=true;return;
  }
  if(dt<=0)return; // hitstop: hold the pose
  float nx=approach(pawVisX[i],targetX,40,dt),ny=approach(pawVisY[i],targetY,40,dt);
  pawVelX[i]=lerp(pawVelX[i],(nx-pawVisX[i])/dt,.35);pawVelY[i]=lerp(pawVelY[i],(ny-pawVisY[i])/dt,.35);
  pawVisX[i]=nx;pawVisY[i]=ny;
}
void updatePawFeel(float dt){
  for(int i=0;i<2;i++)pawPadSquash[i].update(dt);
  heldSwing.update(dt);heldSquash.update(dt);
  if(holdingPaw>=0&&heldItem!=null){
    // Swing opposes horizontal motion, like a weight hanging from the grip.
    heldSwing.target=constrain(-pawVelX[holdingPaw]*.00042,-.32,.32)*vfxAmount;
  }else heldSwing.target=0;
}
float pawPadSquashValue(int i){return liveFrame()?constrain(pawPadSquash[i].value,.78,1.15):1;}
void pawGrabFeel(int which){
  pawPadSquash[which].kick(-7*vfxAmount);heldSquash.kick(4.5*vfxAmount);
  if(millis()-lastPawSound>60){playSfx(SFX_PICKUP,(int)random(-2,3));lastPawSound=millis();}
}
void pawPressFeel(int which){pawPadSquash[which].kick(-5*vfxAmount);}
void pawRejectFeel(){heldSwing.kick(9*vfxAmount);heldSquash.kick(-3*vfxAmount);}
// Gentle idle breathing for resting paws, out of phase with each other.
float pawIdleOffset(int i){
  if(!liveFrame()||vfxAmount<=0)return 0;
  return sin(millis()*.0021+i*1.9)*3.5*vfxAmount;
}
// Soft glow under a paw the pointer can grab.
void drawPawHoverGlow(int i){
  if(activePaw>=0||paused||showHelp||checklistExpanded)return;
  if(!pawHit(i))return;
  wantHandCursor();
  float pulse=.5+.5*sin(millis()*.008);
  pushStyle();noStroke();
  fill(GOLD,(40+40*pulse)*max(.35,vfxAmount));ellipse(pawVisX[i],pawVisY[i]-6,140+10*pulse,124+10*pulse);
  noFill();stroke(GOLD,170);strokeWeight(3);ellipse(pawVisX[i],pawVisY[i]-6,128,112);popStyle();
}
// Held item: swing around the grip contact point, squash around its centre.
void drawHeldItemArt(int which,float x,float y){
  PImage art=ingredientImage(heldItem);
  float len=max(1,dist(x,y,PAW_BASE_X[which],PAW_BASE_Y[which])),dx=(PAW_BASE_X[which]-x)/len,dy=(PAW_BASE_Y[which]-y)/len;
  float contact=pawContactDistance(art,ITEM_SIZE,ITEM_SIZE,dx,dy,1),gx=x+dx*contact,gy=y+dy*contact;
  float squash=constrain(heldSquash.value,.75,1.3);
  pushMatrix();
  translate(gx,gy);rotate(heldSwing.value);translate(-gx,-gy);
  translate(x,y);scale(1/sqrt(squash),squash);translate(-x,-y);
  // Outside the can and COLLECT the item turns ghostly with a coral badge: a drop there
  // only returns it to the can.
  boolean nowhere=heldOutsideDropZones();
  pushStyle();if(nowhere)tint(255,165);
  ingredientArt(heldItem,x,y,ITEM_SIZE);popStyle();
  popMatrix();
  if(nowhere){
    float bx=x+ITEM_SIZE*.34,by=y-ITEM_SIZE*.34;
    pushStyle();noStroke();fill(0,70);ellipse(bx+2,by+3,30,30);fill(0xffda6555);stroke(CREAM);strokeWeight(3);ellipse(bx,by,28,28);
    stroke(CREAM);strokeWeight(3.5);line(bx-6,by-6,bx+6,by+6);line(bx+6,by-6,bx-6,by+6);popStyle();
  }
}
