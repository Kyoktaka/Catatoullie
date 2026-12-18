// Each trash can: loading -> folder -> open-folder transition -> two papers -> search.
float[] canCenters={237,451,643,833,1007};
boolean[] paperRead={false,false};
final float[] PAW_BASE_X={330,950},PAW_BASE_Y={750,750};
final float[] PAW_REST_X={435,845},PAW_REST_Y={515,515};
float[] pawX={435,845},pawY={515,515};
PImage[] pawCaps=new PImage[2],pawForearms=new PImage[2];
float[] asideX=new float[8],asideY=new float[8];
float[] stagedX=new float[16],stagedY=new float[16];
int activePaw=-1,holdingPaw=-1;
GameModel.Item heldItem=null;
float pawOffsetX=0,pawOffsetY=0;
final float PILE_X=640,PILE_Y=357;
ArrayList<GameModel.Item> placedOrder=new ArrayList<GameModel.Item>();
float grabX,grabY;
float heldOffsetX=0,heldOffsetY=0;
boolean heldTravelled=false;
boolean checklistExpanded=false;
int helpPage=0;
float[] trashLidOpen=new float[5];
PImage trashBody,trashLid;
final float TRASH_LEFT=298,TRASH_RIGHT=994,TRASH_TOP=145,TRASH_BOTTOM=613;

void drawOpeningTrashCan(float x,float y,float w,float h,float lidAmount){
  if(trashIcon==null)return;
  if(trashBody==null||trashLid==null){
    trashBody=trashIcon.get();trashLid=trashIcon.get();
    trashBody.loadPixels();trashLid.loadPixels();trashBody.format=ARGB;trashLid.format=ARGB;
    for(int sx=0;sx<trashIcon.width;sx++){
      float middle=1-abs((sx+.5f)*2/trashIcon.width-1);
      int seam=round(trashIcon.height*(.35f+.20f*middle));
      for(int sy=0;sy<trashIcon.height;sy++){
        int index=sy*trashIcon.width+sx;
        if(sy<seam)trashBody.pixels[index]=0;else trashLid.pixels[index]=0;
      }
    }
    trashBody.updatePixels();trashLid.updatePixels();
  }
  image(trashBody,x-w/2,y,w,h);
  pushMatrix();translate(x-w*.32,y+h*.42);rotate(-lidAmount*.29);
  image(trashLid,-w*.18,-h*.42,w,h);popMatrix();
}

void resetPaws(){checklistExpanded=false;activePaw=-1;holdingPaw=-1;heldItem=null;heldOffsetX=0;heldOffsetY=0;for(int i=0;i<2;i++){pawX[i]=PAW_REST_X[i];pawY[i]=PAW_REST_Y[i];}}
void beginMission(int index){
  if(!model.startMission(index)){notifyPlayer(model.feedback);return;}
  previousBestStars=model.bestStars[index];
  ensureFoodArt(index);placedOrder.clear();particles.clear();newReward=false;collectTimes.clear();lastCollectAt=-99999;bagRejectAt=-99999;clearFeel();
  resetPaws();java.util.Arrays.fill(asideX,0);java.util.Arrays.fill(asideY,0);
  java.util.Arrays.fill(stagedX,0);java.util.Arrays.fill(stagedY,0);
  paused=false;showHelp=false;paperRead[0]=false;paperRead[1]=false;toastUntil=0;
  screen=LOADING;transitionStarted=millis();
}
void drawLevelSelect(){
  sceneBackground(selectionBg,0);
  menuPill("LEVEL 1  /  FIND THE PURFECT MEAL",367,26,546,46);
  label(model.completedCount()+" / 5 ingredient sets collected",640,99,18,CREAM);
  float dt=frameDt();int hovered=-1;
  for(int i=0;i<5;i++){
    float x=canCenters[i];boolean unlocked=model.unlocked(i),hover=hit(x-80,400,160,216);
    if(hover)hovered=i;
    // Exponential approach keeps the lid speed identical at 30, 60 or 144 frames per second.
    trashLidOpen[i]=unlocked?approach(trashLidOpen[i],hover?1:0,11,dt):0;
    float open=trashLidOpen[i]*vfxAmount,lift=-7*open;
    pushStyle();noStroke();fill(INK,95-30*open);ellipse(x,617,128-14*open,22-4*open);
    if(!unlocked)tint(145,151,146);
    drawOpeningTrashCan(x,400+lift,160,216,open);noTint();
    if(!unlocked)containImage(lockImg,x-18,502,36,49);
    if(model.completed[i])for(int s=0;s<3;s++){if(s>=model.bestStars[i])tint(70,200);containImage(starImg,x-35+s*25,623,22,22);noTint();}
    if(hover&&unlocked&&vfxAmount>0){
      float pulse=1+sin(millis()*.009)*.09*vfxAmount;
      tint(255,255*vfxAmount);
      containImage(sparkleImg,x-98,432,64*pulse,64*pulse);
      containImage(sparkleImg,x+38,484,42*pulse,42*pulse);
      noTint();
    }
    popStyle();
  }
  if(hovered>=0)drawCanTag(hovered);
  button("LEVELS",28,662,173,39,true);
  label("Choose a can under the lights. Each search lasts two minutes.",736,684,18,CREAM);
}
// A speech-bubble tag names the hovered can, or says why it is locked.
void drawCanTag(int i){
  float x=canCenters[i];boolean unlocked=model.unlocked(i);
  String text=unlocked?GameModel.MISSION_NAMES[i]:"Finish the previous trash can first.";
  pushStyle();textFont(uiFont);textSize(16);float w=min(320,textWidth(tr(text))+36),ty=344;
  float tx=constrain(x-w/2,12,GAME_WIDTH-12-w);
  noStroke();fill(INK,90);rect(tx+3,ty+4,w,36,18);
  fill(unlocked?CREAM:0xff35454a);stroke(INK);strokeWeight(2.5);rect(tx,ty,w,36,18);
  noStroke();triangle(x-9,ty+34,x+9,ty+34,x,ty+46);
  fittedLabel(text,tx+w/2,ty+18,16,w-26,unlocked?INK:CREAM);popStyle();
  if(unlocked)wantHandCursor();
}
void drawLoading(){
  // Only the player's cat, dressed as selected, hops in place while the can loads. The
  // old screen drew it on top of an opening trash can, so the two sprites overlapped.
  sceneBackground(bg,150);
  // Soft spotlight: stacked faint circles fade out at the edges instead of ending in a hard disc.
  pushStyle();noStroke();
  for(int i=0;i<10;i++){float k=1-i/10.0;fill(GOLD,6);ellipse(640,330,90+420*k,90+420*k);}
  for(int i=0;i<6;i++){float k=1-i/6.0;fill(GOLD,8);ellipse(640,438,180+420*k,40+110*k);}
  popStyle();
  float cycle=liveFrame()?((millis()-transitionStarted)%640)/640.0:0;
  float air=liveFrame()?sin(PI*constrain(cycle/.72,0,1))*vfxAmount:0;
  float land=liveFrame()&&cycle>.72?sin(PI*(cycle-.72)/.28)*vfxAmount:0;
  pushStyle();noStroke();fill(0,80*(1-.45*air));ellipse(640,437,170*(1-.25*air),26*(1-.25*air));popStyle();
  pushMatrix();translate(640,436);scale(1+.07*land,1-.09*land+.05*air);translate(-640,-436-26*air);
  avatarShadow=false;catPreview(640,436,250);avatarShadow=true;popMatrix();
  title("MEOW MEOW MEOW...",640,482,24,CREAM);
  float progress=constrain((millis()-transitionStarted)/1500.0,0,1);
  noStroke();fill(CREAM,70);rect(420,518,440,14,7);fill(GOLD);rect(420,518,440*progress,14,7);
  label("Jumping into the next trash can",640,565,17,CREAM);
  if(progress>=1){screen=FOLDER;transitionStarted=millis();}
}
void trashInterior(float shade){sceneBackground(trashBg,shade);drawRestingPaws();}
void drawRestingPaws(){drawPaw(0,PAW_REST_X[0],PAW_REST_Y[0],false);drawPaw(1,PAW_REST_X[1],PAW_REST_Y[1],false);}
void preparePawSprite(int which){
  if(pawCaps[which]!=null)return;
  PImage src=which==0?leftHandImg:rightHandImg;if(src==null)return;
  // Straighten the supplied diagonal sprite once. Keep the paw rigid while only
  // the forearm strip stretches between its wrist and fixed offscreen base.
  float bx=src.width*(which==0?.17:.83),by=src.height*.93;
  float tx=src.width*(which==0?.76:.24),ty=src.height*.17;
  float len=dist(bx,by,tx,ty),ux=(tx-bx)/len,uy=(ty-by)/len;
  float crossScale=132/(src.width*.43),lengthScale=345/len;
  float a=-uy*crossScale,b=ux*crossScale,c=-ux*lengthScale,d=-uy*lengthScale;
  PGraphics strip=createGraphics(260,440);strip.beginDraw();strip.clear();
  strip.applyMatrix(a,b,130-a*bx-b*by,c,d,410-c*bx-d*by);
  strip.image(src,0,0);strip.endDraw();
  pawCaps[which]=strip.get(0,0,260,147);pawForearms[which]=strip.get(0,145,260,265);
  strip.dispose();
}
void drawPaw(int which,float x,float y,boolean carrying){
  if(carrying&&heldItem!=null)drawHeldPaw(which,x,y,PAW_BASE_X[which],PAW_BASE_Y[which],1,ingredientImage(heldItem),ITEM_SIZE,ITEM_SIZE,false);
  else drawPawBack(which,x,y,PAW_BASE_X[which],PAW_BASE_Y[which],1,pawPadSquashValue(which));
  if(carrying&&heldItem!=null){
    if(!heldDragging())clip(TRASH_LEFT,TRASH_TOP,TRASH_RIGHT-TRASH_LEFT,TRASH_BOTTOM-TRASH_TOP);
    drawHeldItemArt(which,x,y);
    drawHeldPaw(which,x,y,PAW_BASE_X[which],PAW_BASE_Y[which],1,ingredientImage(heldItem),ITEM_SIZE,ITEM_SIZE,true);noClip();
  }
}
void drawFolder(){
  trashInterior(30);title("YOU FOUND A RECIPE!",640,96,32,CREAM);
  float bob=sin(millis()*.003)*4*vfxAmount;
  containImage(folderImg,473,200+bob,334,263);
  menuPill(GameModel.MISSION_NAMES[model.missionIndex],460,463,360,46);
  button("OPEN FOLDER",499,560,282,50,true);button("BACK",28,662,128,39,true);
}
void drawOpenFolder(){
  trashInterior(30);float t=constrain((millis()-transitionStarted)/850.0,0,1);
  containImage(openedFolderImg,450-t*15,208-t*12,380+t*30,290+t*24);
  label("Opening your recipe folder...",640,554,20,CREAM);
  if(t>=1)screen=PAPERS;
}
void drawPapers(){
  trashInterior(46);title("TWO NOTES TO READ",640,74,29,CREAM);
  label("Read both notes before starting the search.",640,112,20,CREAM);
  for(int i=0;i<2;i++){
    float x=303+i*367;
    image(paperImg,x,157,307,390);
    if(paperRead[i])drawPaperContents(i,x,157,307,390);
    else {title(i==0?"RECIPE":"COLLECTION",x+153,274,23,INK);wrappedLabel(i==0?"Required ingredients":"How to collect items",x+38,319,231,18,24,INK);button("CLICK TO READ",x+38,411,231,44,true);}
    if(!paperRead[i]||hit(x,157,307,390)){noFill();stroke(GOLD);strokeWeight(3);rect(x+8,165,291,374,6);}
  }
  button("START SEARCH - 2:00",462,588,356,51,paperRead[0]&&paperRead[1]);
  label("The timer starts when you begin searching.",640,658,18,CREAM);
}
void drawPaperContents(int paper,float x,float y,float w,float h){
  pushStyle();textFont(paperFonts[language]);
  pushStyle();textFont(paperFonts[language]);fittedLabel(paper==0?"FIND THESE":"COLLECTION NOTES",x+w/2,y+70,18,w-40,INK);popStyle();
  if(paper==0){
    String[] recipe=GameModel.RECIPES[model.missionIndex];
    for(int i=0;i<recipe.length;i++)wrappedLabel((i+1)+". "+tr(recipe[i]),x+33,y+95+i*23,w-62,15,13,INK);
  }else{
    String[] notes={"Drag a paw to the TOP item (LIFO).","Only NEXT in FIND goes to COLLECT.","Set later items aside. Collect them when NEXT.","Leave junk inside the can.","Two minutes. Ingredients stay uncooked."};
    float noteSize=18,leading=23;
    while(noteSize>15){
      float needed=0;for(String note:notes)needed+=wrappedLines(note,noteSize,w-56).size()*leading+5;
      if(needed<=h-112)break;
      noteSize--;leading=noteSize+5;
    }
    float rowY=y+98;
    for(String note:notes){wrappedLabel(note,x+28,rowY,w-56,noteSize,leading,INK);rowY+=max(1,wrappedLines(note,noteSize,w-56).size())*leading+5;}
  }
  popStyle();
}
void drawGame(){
  sceneBackground(trashBg,24);
  updatePawFeel(feelDt);
  // A grabbed item glides until it sits under the pointer, so the player always
  // drags it directly instead of steering it from up to a hundred pixels away.
  if(heldDragging()&&liveFrame()&&feelDt>0){
    pawOffsetX=approach(pawOffsetX,0,9,feelDt);pawOffsetY=approach(pawOffsetY,0,9,feelDt);
    pawX[activePaw]=constrain(mouseX+pawOffsetX,20,GAME_WIDTH-20);pawY[activePaw]=constrain(mouseY+pawOffsetY,40,GAME_HEIGHT-8);
    if(dist(pawX[activePaw],pawY[activePaw],grabX,grabY)>28)heldTravelled=true;
  }
  clip(TRASH_LEFT,TRASH_TOP,TRASH_RIGHT-TRASH_LEFT,TRASH_BOTTOM-TRASH_TOP);
  drawPlacedItems();drawPile();if(screen==GAME)drawSearchHint();noClip();
  for(int i=0;i<2;i++){
    boolean resting=activePaw!=i&&holdingPaw!=i,carrying=holdingPaw==i&&heldItem!=null;
    if(resting){pawX[i]=lerp(pawX[i],PAW_REST_X[i],pawReturnBlend);pawY[i]=lerp(pawY[i],PAW_REST_Y[i],pawReturnBlend);}
    followPaw(i,carrying?heldPawX():pawX[i],(carrying?heldPawY():pawY[i])+(resting?pawIdleOffset(i):0),feelDt);
  }
  for(int i=0;i<2;i++)if(holdingPaw!=i||heldItem==null){if(screen==GAME)drawPawHoverGlow(i);drawPaw(i,pawVisX[i],pawVisY[i],false);}
  boolean lifted=heldDragging();
  if(heldItem!=null&&!lifted)drawPaw(holdingPaw,pawVisX[holdingPaw],pawVisY[holdingPaw],true);
  // Protected panels render above resting paws and gameplay sprites. An item being
  // dragged is lifted above them, so it never disappears behind FIND or COLLECT.
  drawHealth();drawFindList();drawCollectionBag();
  if(heldItem!=null&&lifted)drawPaw(holdingPaw,pawVisX[holdingPaw],pawVisY[holdingPaw],true);
  if(heldItem!=null){
    pushStyle();noStroke();fill(0,70);rect(354,586,580,45,12);fill(INK,240);rect(350,581,580,45,12);
    fill(model.isNextIngredient(heldItem)?GOLD:heldItem.required?CREAM:MUTED);ellipse(374,603,12,12);
    wrappedLabel(heldItem.name,390,588,525,18,21,CREAM);popStyle();
  }
  String hint=heldItem==null?"Follow FIND in order. Set later ingredients aside to reach the next one.":heldOutsideDropZones()?"Drop inside the can or on COLLECT.":"Collect the next FIND item, or set it aside to reach the next ingredient.";
  pushStyle();textFont(uiFont);textSize(19);float hw=min(1000,textWidth(tr(hint))+40);noStroke();fill(INK,150);rect(640-hw/2,632,hw,30,15);popStyle();
  label(hint,640,646,19,CREAM);
  iconButton("?",1152,25,43,38);iconButton("II",1205,25,43,38);
  if(checklistExpanded&&screen==GAME)drawExpandedChecklist();
}
// After seven idle seconds, point at the next useful item: the NEXT ingredient if it
// is set aside, otherwise the top of the pile that has to move first.
int lastProgressAt=0;
void noteSearchProgress(){lastProgressAt=millis();}
void drawSearchHint(){
  if(!model.searching||heldItem!=null||activePaw>=0||!liveFrame()||paused||showHelp||checklistExpanded)return;
  int idle=millis()-lastProgressAt;if(idle<7000)return;
  float fade=constrain((idle-7000)/600.0,0,1),hx,hy;
  GameModel.Item target=null;
  for(GameModel.Item item:model.staged)if(model.isNextIngredient(item))target=item;
  if(target!=null){int slot=target.id-model.missionIndex*100;hx=stagedX[slot];hy=stagedY[slot];}
  else if(model.top()!=null){hx=PILE_X;hy=PILE_Y;}else return;
  float bob=abs(sin(millis()*.006))*12,r=ITEM_SIZE*.6+6*sin(millis()*.008);
  pushStyle();noFill();stroke(GOLD,190*fade);strokeWeight(4);ellipse(hx,hy,r*2,r*2);
  float ay=max(TRASH_TOP+40,hy-ITEM_SIZE*.6-22-bob);
  fill(GOLD,235*fade);stroke(INK,235*fade);strokeWeight(3);
  beginShape();vertex(hx-7,ay-34);vertex(hx+7,ay-34);vertex(hx+7,ay-14);vertex(hx+16,ay-14);vertex(hx,ay+4);vertex(hx-16,ay-14);vertex(hx-7,ay-14);endShape(CLOSE);
  popStyle();
}
int lastTickSecond=-1;
void drawHealth(){
  // Keep the supplied heart and frame; replace only its interior with countdown fill.
  float x=457,y=21,w=366,h=66,scale=w/458;
  int seconds=(int)Math.ceil(model.remainingMs/1000.0);
  boolean urgent=model.searching&&seconds<=10&&seconds>0;
  if(urgent&&liveFrame()&&seconds!=lastTickSecond){lastTickSecond=seconds;playSfx(SFX_TICK,seconds<=5?1:0);}
  if(!urgent)lastTickSecond=-1;
  float heartbeat=urgent&&liveFrame()?pow((model.remainingMs%1000)/1000.0,5):0;
  pushMatrix();translate(x+40*scale,y+h/2);scale(1+.08*heartbeat);translate(-(x+40*scale),-(y+h/2));
  image(healthImg,x,y,w,h);popMatrix();
  float barX=x+92*scale,barY=y+21*scale,barW=343*scale,barH=40*scale;
  noStroke();fill(0xffa897b0);rect(barX,barY,barW,barH);
  float fraction=constrain(model.remainingMs/(float)GameModel.LIMIT_MS,0,1);
  fill(fraction>.5?0xff75a248:fraction>.25?0xffe0a43a:0xffda6555);rect(barX,barY,barW*fraction,barH);
  fill(255,60);rect(barX,barY,barW*fraction,barH*.3);
  // Star marks: finish before the bar drains past a mark to earn that rating.
  int[] marks={model.threeStarElapsedMs(),model.twoStarElapsedMs()};
  for(int m=0;m<2;m++){
    float remainingAtMark=GameModel.LIMIT_MS-marks[m],mx=barX+barW*remainingAtMark/GameModel.LIMIT_MS;
    boolean missed=model.remainingMs<remainingAtMark;
    stroke(INK,missed?90:200);strokeWeight(2);line(mx,barY,mx,barY+barH);noStroke();
    pushStyle();if(missed)tint(90,170);
    for(int k=0;k<3-m;k++)containImage(starImg,mx-(3-m)*7+k*14-7,barY-17,14,14);popStyle();
  }
  pushMatrix();translate(x+239*scale,y+40*scale);scale(1+.12*heartbeat);
  // A cream pill keeps the digits clear of the star marks that cross the bar.
  pushStyle();noStroke();fill(0,40);rect(-35,-12,70,27,13);fill(0xfffff6e0,230);rect(-35,-14,70,27,13);
  textFont(headingFont);fittedLabel(nf(seconds/60,1)+":"+nf(seconds%60,2),0,0,23,200,INK);popStyle();popMatrix();
  label("LEVEL 1  /  "+GameModel.MISSION_NAMES[model.missionIndex],640,117,18,CREAM);
}
void drawFindList(){
  image(paperImg,22,115,264,467);title("FIND",105,178,24,INK);button("VIEW",180,163,80,31,true);
  String[] recipe=GameModel.RECIPES[model.missionIndex];
  for(int i=0;i<recipe.length;i++){
    boolean found=false;for(GameModel.Item item:model.collected)if(item.name.equals(recipe[i]))found=true;
    float y=210+i*26;
    if(!found&&i==model.collected.size()){
      float pulse=liveFrame()?.5+.5*sin(millis()*.006):.5;
      noStroke();fill(GOLD,150+70*pulse);rect(35,y-13,239,28,4);
      fill(INK);triangle(29,y-5,29,y+7,35,y+1);
    }
    boolean newest=found&&i==model.collectedCount()-1&&liveFrame()&&millis()-lastCollectAt<420;
    float tick=newest?easeOutCubic((millis()-lastCollectAt)/260.0):1;
    if(newest){noStroke();fill(0xff75a248,110*(1-tick));rect(35,y-13,239,28,4);}
    noFill();stroke(INK);strokeWeight(1.3);rect(46,y-7,12,12);
    if(found){
      stroke(0xff417c4d);strokeWeight(3);
      float a=constrain(tick/.35,0,1),b=constrain((tick-.35)/.65,0,1);
      line(47,y,lerp(47,51,a),lerp(y,y+4,a));
      if(b>0)line(51,y+4,lerp(51,60,b),lerp(y+4,y-7,b));
    }
    pushStyle();fill(found?0xff417c4d:INK);textAlign(LEFT,CENTER);
    float itemSize=16;
    while(itemSize>14&&wrappedLines(recipe[i],itemSize,194).size()>2)itemSize--;
    ArrayList<String> lines=wrappedLines(recipe[i],itemSize,194);
    wrappedLabel(recipe[i],69,y-(lines.size()>1?13:7),194,itemSize,itemSize-1,found?0xff35643d:INK);
    popStyle();
  }
  if(model.collectedCount()<recipe.length){
    String next=phrase("NEXT: {0}",tr(recipe[model.collectedCount()]));float nextSize=17;
    while(nextSize>14&&wrappedLines(next,nextSize,224).size()>2)nextSize--;
    wrappedLabel(next,42,512,224,nextSize,nextSize+1,0xff805500);
  }
  label(model.collectedCount()+" / "+recipe.length+" collected",154,562,17,INK);
}
void drawExpandedChecklist(){
  pushStyle();noStroke();fill(INK,205);rect(0,0,GAME_WIDTH,GAME_HEIGHT);
  panel(270,38,740,630);textFont(paperFonts[language]);title("FIND THESE",580,78,27,INK);
  button("CLOSE",830,57,150,40,true);
  String[] recipe=GameModel.RECIPES[model.missionIndex];
  for(int i=0;i<recipe.length;i++){
    float y=117+i*40;boolean found=i<model.collectedCount(),next=i==model.collectedCount();
    if(next){fill(GOLD,170);noStroke();rect(291,y-2,696,39,6);}
    noFill();stroke(found?0xff35643d:INK);strokeWeight(2);rect(308,y+10,16,16);
    if(found){line(310,y+18,316,y+24);line(316,y+24,328,y+8);}
    wrappedLabel(recipe[i],343,y,510,20,20,found?0xff35643d:INK);
    if(next)fittedLabel("NEXT",922,y+16,15,110,INK);
  }
  fittedLabel(model.collectedCount()+" / "+recipe.length+" collected",640,620,18,660,INK);
  fittedLabel("The timer keeps running while viewing this list.",640,648,16,680,INK);popStyle();
}
Spring bagPunch=new Spring(1,380,15);
int bagRejectAt=-99999,lastCollectAt=-99999;
HashMap<GameModel.Item,Integer> collectTimes=new HashMap<GameModel.Item,Integer>();
// Drops land on COLLECT with a little forgiveness around the panel edge.
boolean overCollect(float x,float y){return x>=996&&x<=1262&&y>=138&&y<=590;}
void drawCollectionBag(){
  boolean hover=heldItem!=null&&hit(1010,150,243,422);
  boolean nextHeld=heldItem!=null&&model.isNextIngredient(heldItem);
  bagPunch.update(feelDt);
  float s=liveFrame()?constrain(bagPunch.value,.9,1.12):1;
  pushMatrix();translate(1131,361);scale(s);translate(-1131,-361);
  pushStyle();noStroke();fill(0,60);rect(1015,157,243,422,6);popStyle();
  panel(1010,150,243,422);
  pushStyle();noStroke();fill(GOLD);rect(1013,153,237,52,2);popStyle();
  title("COLLECT",1131,180,24,INK);
  String bagHint=heldItem==null?"Follow the order on FIND":nextHeld?"Correct next ingredient":"Drop the highlighted FIND item";
  fittedLabel(bagHint,1131,222,17,220,nextHeld?0xff35643d:INK);
  if(nextHeld&&!hover){
    float pulse=liveFrame()?.5+.5*sin(millis()*.01):1;
    noFill();stroke(GOLD,140+115*pulse);strokeWeight(4+3*pulse);rect(1006,146,251,430,10);
  }
  if(hover){noFill();stroke(nextHeld?GOLD:0xffcf6f67);strokeWeight(6);rect(1012,152,239,418,8);}
  if(liveFrame()&&millis()-bagRejectAt<380){
    float t=(millis()-bagRejectAt)/380.0;noStroke();fill(0xffda6555,120*(1-t));rect(1012,152,239,418,6);
  }
  for(int i=0;i<model.collected.size();i++){
    GameModel.Item item=model.collected.get(i);float pop=1;
    Integer at=collectTimes.get(item);
    if(at!=null&&liveFrame()){float t=(millis()-at)/340.0;if(t<1)pop=max(0,easeOutBack(t));}
    ingredientArt(item,1052+(i%3)*76,272+(i/3)*68,45*pop);
  }
  if(model.collected.isEmpty()){containImage(folderImg,1064,331,136,112);label("Your finds go in this bag",1131,480,17,INK);}
  label("Collected for later",1131,538,18,INK);
  popMatrix();
}
void drawPile(){
  int count=model.pile.size();int start=max(0,count-10);
  pushStyle();noStroke();fill(INK,65);ellipse(PILE_X,PILE_Y+94,315,92);popStyle();
  for(int i=start;i<count;i++){
    GameModel.Item item=model.pile.get(i);int depth=count-1-i;
    if(item==heldItem)continue;
    float spread=depth==0?0:((item.id*47)%145-72);
    float x=PILE_X+spread,y=PILE_Y+depth*9+(depth==0?0:(item.id*13)%23);
    pushMatrix();translate(x,y);rotate(((item.id*19)%41-20)*PI/180);
    ingredientArt(item,0,0,ITEM_SIZE);popMatrix();
  }
}
void drawPlacedItems(){
  for(GameModel.Item item:placedOrder){
    if(item==heldItem||item.state==GameModel.COLLECTED)continue;
    int slot=item.id-model.missionIndex*100;
    ingredientArt(item,stagedX[slot],stagedY[slot],ITEM_SIZE);
  }
}
boolean insideTrash(float x,float y){
  // Keep the full-size art within the interior, clear of the FIND and COLLECT panels.
  // Placement uses the paw center so the visible rim is reachable without an inset dead zone.
  // The visible interior is wider than the old ellipse. Full sprite extents are
  // constrained separately, so a drop at an edge remains visible and retrievable.
  return x>=TRASH_LEFT&&x<=TRASH_RIGHT&&y>=TRASH_TOP&&y<=TRASH_BOTTOM;
}
// Result timeline (ms since the screen opened). Offscreen renders show the end state.
float resultAge(){return liveFrame()?millis()-screenChangedAt:99999;}
int starsAnnounced=0,previousBestStars=0;
// Rotating light rays behind a victory sign.
void drawVictoryRays(float cx,float cy,float alpha){
  if(vfxAmount<=0)return;
  pushStyle();pushMatrix();translate(cx,cy);rotate(liveFrame()?millis()*.00018:0);noStroke();
  for(int i=0;i<14;i++){rotate(TWO_PI/14);fill(GOLD,alpha*vfxAmount);triangle(0,0,-46,-560,46,-560);}
  popMatrix();popStyle();
}
// Stars drop in one by one with a squash, a chime and a sparkle.
void drawResultStars(int earned,float[] cx,float[] cy,float size){
  float age=resultAge();
  for(int i=0;i<3;i++){
    float t=(age-380-i*260)/320.0;
    boolean on=i<earned;
    if(on&&t>=0&&starsAnnounced==i&&liveFrame()){starsAnnounced++;playSfx(SFX_STAR,i);burst(cx[i],cy[i],14,GOLD);ringPulse(cx[i],cy[i],size*.75,GOLD);addShake(.08);}
    float pop=on?(t<0?0:easeOutBack(min(1,t))):1;
    pushStyle();
    // Empty sockets first, so the earned stars fill visible slots.
    tint(40,150);containImage(starImg,cx[i]-size/2,cy[i]-size/2,size,size);noTint();
    if(on&&pop>0){float sz=size*pop;containImage(starImg,cx[i]-sz/2,cy[i]-sz/2,sz,sz);}
    popStyle();
  }
}
void drawCongrats(){
  drawGame();
  float age=resultAge(),fade=easeOutCubic(age/300.0);
  pushStyle();noStroke();fill(INK,195*fade);rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();
  drawVictoryRays(640,210,26*fade);
  float drop=liveFrame()?(1-easeOutBack(min(1,age/420.0)))*-120:0;
  pushMatrix();translate(0,drop);
  victorySign("INGREDIENTS COLLECTED!",phrase("Stage {0} - Level {1}",model.missionIndex+1,1));popMatrix();
  drawResultStars(model.lastStars,new float[]{510,640,770},new float[]{385,370,385},112);
  if(model.lastStars>previousBestStars&&previousBestStars>0&&age>1300)drawRibbon("NEW BEST!",846,112,GOLD);
  victoryButton(model.missionIndex<4?"NEXT TRASH":"NEXT LEVEL",500,466,280,58,model.missionIndex<4||level2Unlocked());
  victoryButton("MAIN MENU",500,538,280,52,true);
  victoryButton("RETRY TRASH",500,604,280,52,true);
  int hat=wardrobe.rewardHats[model.missionIndex],accessory=wardrobe.rewardAccessories[model.missionIndex];
  if(hat>=0&&accessory>=0)drawRewardCard(newReward?"NEW WARDROBE FINDS":"STAGE REWARDS",hats[hat],wardrobeHatNames[hat],accessoryImages[accessory],wardrobeAccessoryNames[accessory],955,300,age);
}
// A pinned card that slides in after the stars, showing the cosmetics this stage awards.
void drawRewardCard(String heading,PImage hatArt,String hatName,PImage accessoryArt,String accessoryName,float x,float y,float age){
  float t=easeOutBack(constrain((age-1250)/420.0,0,1));if(t<=0)return;
  float bob=liveFrame()?sin(millis()*.003)*3*vfxAmount:0;
  pushStyle();pushMatrix();translate(x+150,y+110+bob+(1-t)*60);rotate(.03*(1-t)-.02);scale(.8+.2*t);translate(-150,-110);
  noStroke();fill(0,90);rect(6,8,300,222,18);
  stroke(INK);strokeWeight(3);fill(0xfff6ecd4);rect(0,0,300,222,18);
  noStroke();fill(GOLD);rect(3,3,294,44,15,15,0,0);
  fittedLabel(heading,150,25,18,270,INK);
  fill(0xffe8dcc7);rect(18,60,124,112,12);rect(158,60,124,112,12);
  containImage(hatArt,30,68,100,92);containImage(accessoryArt,170,68,100,92);
  fittedLabel(hatName,80,192,15,128,INK);fittedLabel(accessoryName,220,192,15,128,INK);
  popMatrix();popStyle();
}
void drawRibbon(String text,float cx,float cy,int ink){
  pushStyle();textFont(headingFont);textSize(20);float w=textWidth(tr(text))+48;
  float pulse=liveFrame()?1+.04*sin(millis()*.01):1;
  pushMatrix();translate(cx,cy);scale(pulse);rotate(-.04);
  noStroke();fill(0,80);rect(-w/2+3,-17,w,36,4);fill(ink);rect(-w/2,-20,w,36,4);
  fill(INK);triangle(-w/2,-20,-w/2-14,-2,-w/2,16);triangle(w/2,-20,w/2+14,-2,w/2,16);
  fittedLabel(text,0,-2,20,w-20,INK);popMatrix();popStyle();
}
void drawTimeUp(){
  trashInterior(155);
  float age=resultAge(),t=easeOutBack(min(1,age/360.0));
  // The cat peeks over the card, ears drooping a little.
  pushMatrix();translate(640,175);rotate(liveFrame()?sin(millis()*.0016)*.03:0);translate(-640,-175);
  catPreview(640,215,150);popMatrix();
  pushMatrix();translate(640,345);scale(lerp(.9,1,t));translate(-640,-345);
  pushStyle();noStroke();fill(0,90);rect(399,175,496,355,10);popStyle();
  panel(392,167,496,355);
  pushStyle();noStroke();fill(0xffda6555);rect(395,170,490,6,3);popStyle();
  title("TIME'S UP!",640,214,40,INK);
  label("Your paws need another try.",640,258,21,INK);
  int found=model.collectedCount(),need=GameModel.RECIPES[max(0,model.missionIndex)].length;
  pushStyle();noStroke();fill(INK,40);rect(452,286,376,16,8);fill(0xff75a248);rect(452,286,376*found/(float)need,16,8);popStyle();
  label(phrase("{0} / {1} collected",found,need),640,318,16,INK);
  label("A fresh search gives you two full minutes.",640,348,16,INK);
  button("RETRY TRASH",474,383,332,48,true);button("TRASH CANS",474,451,332,48,true);
  popMatrix();
}
// Shared pause card for every level: ink panel, gold rule, pop-in.
void pauseCard(float x,float y,float w,float h){
  pushStyle();noStroke();fill(INK,205*overlayFade());rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();
  beginPopIn(x+w/2,y+h/2);
  pushStyle();noStroke();fill(0,110);rect(x+6,y+9,w,h,16);
  stroke(GOLD);strokeWeight(3);fill(0xff1d2c33);rect(x,y,w,h,16);
  noStroke();fill(GOLD,60);rect(x+24,y+86,w-48,2);
  // Two little paw prints decorate the header.
  fill(GOLD,120);for(int side=-1;side<=1;side+=2){float px=x+w/2+side*(w/2-46),py=y+48;ellipse(px,py+6,18,15);for(int k=0;k<3;k++)ellipse(px-9+k*9,py-6-(k==1?3:0),7,8);}
  popStyle();
}
void drawPause(){
  pauseCard(420,128,440,540);
  title("TAKE A PAWS",640,180,42,CREAM);
  pauseTextButton("RESUME",466,252,348,49,true);pauseTextButton("RESTART TRASH",466,321,348,49,true);pauseTextButton("TRASH CANS",466,390,348,49,true);pauseTextButton("MAIN MENU",466,459,348,49,true);
  label("The countdown is paused.",640,548,20,MUTED);
  drawStageSensitivity(450,601);
  endPopIn();
}
void drawHelp(){
  pushStyle();noStroke();fill(INK,210*overlayFade());rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();
  beginPopIn(640,360);
  pushStyle();noStroke();fill(0,90);rect(238,110,816,516,6);popStyle();
  panel(232,102,816,516);
  String[] headings={"Follow the recipe","Pick up the top item","Sort what you find","Finish the search"};
  String[] first={"Read FIND from top to bottom. The highlighted row is the item you need next.","Drag either paw to the pile. Only the top item can be lifted.","Drop the next FIND item in COLLECT. Set later ingredients beside the pile.","Pick up set-aside ingredients when they become NEXT. Finish before the timer ends."};
  String[] second={"The timer pauses while this guide is open.","You can release your paw, then drag it again.","Junk stays inside the can. It cannot go in COLLECT.","Pause or restart this trash can at any time."};
  PImage[] pictures={paperImg,leftHandImg,trashIcon,starImg};
  title(headings[helpPage],640,158,30,INK);
  float bob=liveFrame()?sin(millis()*.004)*4*vfxAmount:0;
  containImage(pictures[helpPage],282,240+bob,190,224);
  wrappedLabel(first[helpPage],510,236,490,23,30,INK);
  float secondY=max(370,248+wrappedLines(first[helpPage],23,490).size()*30);
  wrappedLabel(second[helpPage],510,secondY,490,20,27,INK);
  // Page dots replace a bare counter.
  pushStyle();noStroke();for(int i=0;i<4;i++){fill(i==helpPage?GOLD:0xffc9bfa5);float d=i==helpPage?14:10;ellipse(613+i*18,514,d,d);}popStyle();
  button("BACK",269,545,180,46,helpPage>0);
  button(helpPage==3?"CLOSE":"NEXT",831,545,180,46,true);
  endPopIn();
}
void mousePressed(){
  if(mouseButton!=LEFT)return;
  applyFocusPause();
  int origin=screen;settleInputClock();if(screen!=origin)return;
  playUiSound();
  if(screen==GAME&&checklistExpanded){if(hit(830,57,150,40))checklistExpanded=false;return;}
  if(kitchenMousePressed())return;
  if(showHelp){if(hit(269,545,180,46)&&helpPage>0)helpPage--;else if(hit(831,545,180,46)){if(helpPage==3)showHelp=false;else helpPage++;}return;}
  if(paused){if(stageSensitivityMouse(450,601))return;if(hit(466,252,348,49))paused=false;else if(hit(466,321,348,49))beginMission(model.missionIndex);else if(hit(466,390,348,49)){paused=false;resetPaws();screen=LEVEL_SELECT;}else if(hit(466,459,348,49))goMenu();return;}
  if(menuMousePressed())return;
  if(screen==CUTSCENE){if(hit(1020,660,220,43))finishCutscene();return;}
  if(screen==LEVEL_SELECT){if(hit(28,662,173,39)){openWorldSelection();return;}for(int i=0;i<5;i++)if(hit(canCenters[i]-80,400,160,216)){beginMission(i);return;}}
  else if(screen==FOLDER){if(hit(473,200,334,309)||hit(499,560,282,50)){screen=OPEN_FOLDER;transitionStarted=millis();playUiSound();}else if(hit(28,662,128,39))screen=LEVEL_SELECT;}
  else if(screen==PAPERS){
    for(int i=0;i<2;i++)if(hit(303+i*367,157,307,390)){paperRead[i]=true;playUiSound();return;}
    if(paperRead[0]&&paperRead[1]&&hit(462,588,356,51)){model.beginSearch();lastTick=millis();screen=GAME;resetPaws();noteSearchProgress();}
  }else if(screen==GAME)gameMousePressed();
  else if(screen==CONGRATS){if(hit(500,466,280,58)){if(model.missionIndex<4)beginMission(model.missionIndex+1);else if(level2Unlocked())startEndingMovie(1);}else if(hit(500,538,280,52))goMenu();else if(hit(500,604,280,52))beginMission(model.missionIndex);}
  else if(screen==TIME_UP){if(hit(474,383,332,48))beginMission(model.missionIndex);else if(hit(474,451,332,48))screen=LEVEL_SELECT;}
}
boolean pawHit(int i){float x=holdingPaw==i&&heldItem!=null?heldPawX():pawX[i],y=holdingPaw==i&&heldItem!=null?heldPawY():pawY[i];float reach=.75+.25*sensitivity,dx=(mouseX-x)/(64*reach),dy=(mouseY-y)/(59*reach);return dx*dx+dy*dy<=1;}
void gameMousePressed(){
  if(hit(180,163,80,31)){checklistExpanded=true;activePaw=-1;return;}
  if(hit(1152,25,43,38)){activePaw=-1;helpPage=0;showHelp=true;return;}if(hit(1205,25,43,38)){activePaw=-1;paused=true;return;}
  // A held object belongs to its paw until deposited; the other paw cannot steal it.
  for(int i=1;i>=0;i--)if(pawHit(i)&&(holdingPaw<0||holdingPaw==i)){
    if(holdingPaw==i)settleHeldPaw();
    activePaw=i;pawOffsetX=pawX[i]-mouseX;pawOffsetY=pawY[i]-mouseY;pawPressFeel(i);return;
  }
  if(hit(520,266,240,231)){notifyPlayer("Use your paw to grab the top item of the stack.");ringPulse(pawVisX[mouseX<640?0:1],pawVisY[mouseX<640?0:1],80,GOLD);}
}
void movePaw(){
  if(activePaw<0)return;
  // The paw follows the pointer across the whole canvas. It used to stop at x 45-1230 and
  // y 132-634, and a held item stopped at the bin wall, so drags outside the can or toward
  // COLLECT looked frozen while the pointer kept moving.
  pawX[activePaw]=constrain(mouseX+pawOffsetX,20,GAME_WIDTH-20);pawY[activePaw]=constrain(mouseY+pawOffsetY,40,GAME_HEIGHT-8);
  float x=pawX[activePaw],y=pawY[activePaw];
  // Collision is checked against the grabbing tip, never a lower stack layer.
  if(heldItem==null){
    if(model.top()!=null&&ingredientHit(model.top(),PILE_X,PILE_Y,x,y))heldItem=model.top();
    for(int i=placedOrder.size()-1;heldItem==null&&i>=0;i--){
      GameModel.Item item=placedOrder.get(i);int slot=item.id-model.missionIndex*100;
      if(ingredientHit(item,stagedX[slot],stagedY[slot],x,y)||abs(x-stagedX[slot])<=ingredientWidth(item)/2+sensitivityMargin()&&abs(y-stagedY[slot])<=ingredientHeight(item)/2+sensitivityMargin()){heldItem=item;break;}
    }
    if(heldItem==null&&model.top()!=null&&abs(x-PILE_X)<91+24*(sensitivity-1)&&abs(y-PILE_Y)<83+24*(sensitivity-1))heldItem=model.top();
    if(heldItem!=null){
      int slot=heldItem.id-model.missionIndex*100;boolean placed=placedOrder.contains(heldItem);
      pawX[activePaw]=placed?stagedX[slot]:PILE_X;pawY[activePaw]=placed?stagedY[slot]:PILE_Y;
      heldOffsetX=0;heldOffsetY=0;pawOffsetX=pawX[activePaw]-mouseX;pawOffsetY=pawY[activePaw]-mouseY;
      holdingPaw=activePaw;grabX=pawX[activePaw];grabY=pawY[activePaw];heldTravelled=false;burst(x,y,8,GOLD);playUiSound();
      pawGrabFeel(activePaw);noteSearchProgress();
    }
  }else if(dist(x,y,grabX,grabY)>28)heldTravelled=true;
}
void mouseDragged(){applyFocusPause();if(screen==GAME&&checklistExpanded)return;kitchenMouseDragged();menuMouseDragged();if(screen==GAME&&!paused&&!showHelp)movePaw();}
void mouseReleased(){
  if(mouseButton!=LEFT)return;
  applyFocusPause();
  if(screen==LEVEL3_ENTRY){mealMouseReleased();return;}
  if(screen>=COOK_SELECT){kitchenMouseReleased();return;}
  menuMouseReleased();if(screen!=GAME||paused||showHelp||checklistExpanded||activePaw<0)return;
  int now=millis();model.tick(max(0,now-lastTick));lastTick=now;
  if(model.failed){resetPaws();screen=TIME_UP;return;}
  movePaw();int which=activePaw;activePaw=-1;
  if(heldItem==null)return;
  float x=pawX[which],y=pawY[which];boolean accepted=false;
  if(overCollect(x,y)||overCollect(mouseX,mouseY)){
    if(!heldItem.required)model.feedback="Leave that in the can. Set it beside the pile.";
    else accepted=model.isStaged(heldItem)?model.collectStaged(heldItem):model.collectTop(heldItem);
    if(accepted){placedOrder.remove(heldItem);burst(x,y,28,GOLD);collectFeel(heldItem,x,y);}
    else rejectFeel();
  }else if(insideTrash(x,y)&&heldTravelled){
    accepted=model.isStaged(heldItem)||model.aside.contains(heldItem)||model.setAsideTop(heldItem);
    if(accepted){
      int slot=heldItem.id-model.missionIndex*100;
      stagedX[slot]=ingredientPlaceX(heldItem,x+heldOffsetX);stagedY[slot]=ingredientPlaceY(heldItem,y+heldOffsetY);
      placedOrder.remove(heldItem);placedOrder.add(heldItem);
      model.feedback=heldItem.required?"Ingredient set aside. Follow FIND in order.":"Junk stays inside the can.";
      burst(x,y,10,MUTED);setAsideFeel(stagedX[slot],stagedY[slot]);
    }
  }else {settleHeldPaw();if(heldTravelled){notifyPlayer("Drop inside the can or on COLLECT.");pawRejectFeel();}return;}
  notifyPlayer(model.feedback);
  if(accepted){heldItem=null;holdingPaw=-1;playUiSound();}else settleHeldPaw();
  if(model.missionComplete()){grantMissionReward();playMeow();resetPaws();screen=CONGRATS;toastUntil=0;starsAnnounced=0;missionCompleteFeel();saveProgress();}
}
void keyPressed(){
  applyFocusPause();
  if(keyEvent!=null&&keyEvent.isAutoRepeat()){if(key==ESC)key=0;return;}
  int origin=screen;settleInputClock();if(screen!=origin){if(key==ESC)key=0;return;}
  if(screen==GAME&&checklistExpanded){if(key==ESC){key=0;checklistExpanded=false;}return;}
  if(showHelp){
    if(key==ESC){key=0;showHelp=false;}
    else if(key==CODED&&keyCode==LEFT)helpPage=max(0,helpPage-1);
    else if(key==CODED&&keyCode==RIGHT||key==' '||key==ENTER||key==RETURN){if(helpPage==3)showHelp=false;else helpPage++;}
    return;
  }
  if(mealKeyPressed())return;
  if(optionsKeyPressed())return;
  if(screen>=COOK_SELECT){
    if(screen==COOK_TUTORIAL&&tutorialPage==1&&(key=='s'||key=='S')){tutorialPage++;kitchenStorage=-1;tutorialDragging=false;kitchenHeld="";return;}
    if(screen==COOK_GAME&&kitchenPaused&&stageSensitivityKey())return;
    if(screen==COOK_GAME&&!kitchenPaused&&kitchenStorage<0&&!kitchenNote&&!kitchenStove&&key==' '&&cooking.choppingByHand()){kitchenChop();return;}
    if((screen==COOK_TIMEOUT||screen==COOK_SUCCESS||screen==COOK_GAME&&kitchenPaused)&&(key=='r'||key=='R')){startCooking(cooking.dish);return;}
    if(key==ESC){key=0;if(screen==COOK_GAME){if(kitchenStorage>=0||kitchenNote||kitchenStove){kitchenStorage=-1;kitchenNote=false;kitchenStove=false;return;}kitchenPaused=!kitchenPaused;kitchenHeld="";lastTick=millis();}else if(screen==ENDING_MOVIE)finishEndingMovie();else if(screen==COOK_TUTORIAL)finishKitchenTutorial();else if(screen==COOK_LOADING){if(kitchenLoadingCanExit())openCookingSelection();}else if(screen==COOK_SELECT||screen==LEVEL3_ENTRY)openWorldSelection();else goMenu();return;}
    if(screen==ENDING_MOVIE&&(key==' '||key==ENTER||key==RETURN)){finishEndingMovie();return;}
    if(screen==COOK_GAME&&key==CODED&&keyCode==java.awt.event.KeyEvent.VK_F3){fifoDebug=!fifoDebug;return;}
    if(screen==COOK_GAME&&(key=='h'||key=='H'||key=='?')){clearKitchenInput();tutorialPage=0;tutorialPractice=false;tutorialReplay=true;screen=COOK_TUTORIAL;return;}
    return;
  }
  if(screen==GAME&&paused&&stageSensitivityKey())return;
  if((screen==TIME_UP||screen==CONGRATS||screen==GAME&&paused)&&(key=='r'||key=='R')){beginMission(model.missionIndex);return;}
  if(key==ESC){key=0;if(showHelp)showHelp=false;else if(screen==GAME){paused=!paused;activePaw=-1;}else if(screen==CUTSCENE)finishCutscene();else if(screen==LEVEL_SELECT)openWorldSelection();else if(screen==LOADING||screen==FOLDER||screen==OPEN_FOLDER||screen==PAPERS){resetPaws();screen=LEVEL_SELECT;}else goMenu();return;}
  if(screen==CUTSCENE&&(key==' '||key==ENTER||key==RETURN))finishCutscene();
  if(screen==GAME&&!paused&&(key=='?'||key=='h'||key=='H')){showHelp=true;helpPage=0;activePaw=-1;}
}

// ---- Level 1 feedback hooks ------------------------------------------------------------
int collectStreak=0;
void collectFeel(GameModel.Item item,float x,float y){
  collectStreak++;nextToastTone=2;lastCollectAt=millis();collectTimes.put(item,millis());noteSearchProgress();
  int slot=model.collectedCount()-1;
  ringPulse(1052+(slot%3)*76,272+(slot/3)*68,48,GOLD);
  floatText(item.name,x,y-60,0xffb8f08a,24);
  playSfx(SFX_COLLECT,min(collectStreak-1,7));
  bagPunch.kick(2.2*vfxAmount);hitstop(55);addShake(.1);
}
void rejectFeel(){
  collectStreak=0;nextToastTone=1;bagRejectAt=millis();pawRejectFeel();playSfx(SFX_WRONG,0);addShake(.22);bagPunch.kick(-1.2*vfxAmount);
}
void setAsideFeel(float x,float y){
  dustPuff(x,y+ITEM_SIZE*.3,8);playSfx(SFX_THUD,0);addShake(.05);noteSearchProgress();
}
void missionCompleteFeel(){
  collectStreak=0;hitstop(110);addShake(.32);flash(0xffffffff,.35);
  confetti(640,170,70,360);playSfx(SFX_WIN,0);
}
