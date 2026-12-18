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
  ensureFoodArt(index);placedOrder.clear();particles.clear();newReward=false;
  resetPaws();java.util.Arrays.fill(asideX,0);java.util.Arrays.fill(asideY,0);
  java.util.Arrays.fill(stagedX,0);java.util.Arrays.fill(stagedY,0);
  paused=false;showHelp=false;paperRead[0]=false;paperRead[1]=false;toastUntil=0;
  screen=LOADING;transitionStarted=millis();
}
void drawLevelSelect(){
  sceneBackground(selectionBg,0);
  menuPill("LEVEL 1  /  FIND THE PURFECT MEAL",367,26,546,46);
  label(model.completedCount()+" / 5 ingredient sets collected",640,99,18,CREAM);
  for(int i=0;i<5;i++){
    float x=canCenters[i];boolean unlocked=model.unlocked(i),hover=hit(x-80,400,160,216);
    pushStyle();noStroke();fill(INK,95);ellipse(x,617,128,22);
    if(!unlocked)tint(145,151,146);
    trashLidOpen[i]=unlocked?lerp(trashLidOpen[i],hover?1:0,.18):0;
    drawOpeningTrashCan(x,400,160,216,trashLidOpen[i]*vfxAmount);noTint();
    if(!unlocked)containImage(lockImg,x-18,502,36,49);
    if(model.completed[i])for(int s=0;s<model.bestStars[i];s++)containImage(starImg,x-35+s*25,623,22,22);
    if(hover&&vfxAmount>0){
      float pulse=1+sin(millis()*.009)*.09*vfxAmount;
      tint(255,255*vfxAmount);
      containImage(sparkleImg,x-98,432,64*pulse,64*pulse);
      containImage(sparkleImg,x+38,484,42*pulse,42*pulse);
      noTint();
    }
    popStyle();
  }
  button("LEVELS",28,662,173,39,true);
  label("Choose a can under the lights. Each search lasts two minutes.",736,684,18,CREAM);
}
void drawLoading(){
  sceneBackground(bg,115);
  float opening=constrain((millis()-transitionStarted)/850.0,0,1);
  drawOpeningTrashCan(640,272,204,274,opening*vfxAmount);
  catPreview(640,405,184);
  title("MEOW MEOW MEOW...",640,465,24,CREAM);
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
  else drawPawBack(which,x,y,PAW_BASE_X[which],PAW_BASE_Y[which],1);
  if(carrying&&heldItem!=null){
    clip(TRASH_LEFT,TRASH_TOP,TRASH_RIGHT-TRASH_LEFT,TRASH_BOTTOM-TRASH_TOP);
    ingredientArt(heldItem,x,y,ITEM_SIZE);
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
void drawBriefing(){drawPapers();}
void drawGame(){
  sceneBackground(trashBg,24);
  clip(TRASH_LEFT,TRASH_TOP,TRASH_RIGHT-TRASH_LEFT,TRASH_BOTTOM-TRASH_TOP);
  drawPlacedItems();drawPile();noClip();
  for(int i=0;i<2;i++){
    if(activePaw!=i&&holdingPaw!=i){pawX[i]=lerp(pawX[i],PAW_REST_X[i],pawReturnBlend);pawY[i]=lerp(pawY[i],PAW_REST_Y[i],pawReturnBlend);}
    if(holdingPaw!=i||heldItem==null)drawPaw(i,pawX[i],pawY[i],false);
  }
  if(heldItem!=null)drawPaw(holdingPaw,heldPawX(),heldPawY(),true);
  // Protected panels always render above paws and gameplay sprites.
  drawHealth();drawFindList();drawCollectionBag();
  if(heldItem!=null){pushStyle();noStroke();fill(INK,240);rect(350,581,580,45,8);wrappedLabel(heldItem.name,365,588,550,18,21,CREAM);popStyle();}
  label(heldItem==null?"Follow FIND in order. Set later ingredients aside to reach the next one.":"Collect the next FIND item, or set it aside to reach the next ingredient.",640,646,19,CREAM);
  button("?",1152,25,43,38,true);button("II",1205,25,43,38,true);
  if(checklistExpanded&&screen==GAME)drawExpandedChecklist();
}
void drawHealth(){
  // Keep the supplied heart and frame; replace only its interior with countdown fill.
  float x=457,y=21,w=366,h=66,scale=w/458;
  image(healthImg,x,y,w,h);
  noStroke();fill(0xffa897b0);rect(x+92*scale,y+21*scale,343*scale,40*scale);
  float fraction=model.remainingMs/(float)GameModel.LIMIT_MS;
  fill(fraction>.33?0xff75a248:0xffda6555);rect(x+92*scale,y+21*scale,343*scale*constrain(fraction,0,1),40*scale);
  int seconds=(int)Math.ceil(model.remainingMs/1000.0);
  title(nf(seconds/60,1)+":"+nf(seconds%60,2),x+239*scale,y+40*scale,23,INK);
  label("LEVEL 1  /  "+GameModel.MISSION_NAMES[model.missionIndex],640,117,18,CREAM);
}
void drawFindList(){
  image(paperImg,22,115,264,467);title("FIND",105,178,24,INK);button("VIEW",180,163,80,31,true);
  String[] recipe=GameModel.RECIPES[model.missionIndex];
  for(int i=0;i<recipe.length;i++){
    boolean found=false;for(GameModel.Item item:model.collected)if(item.name.equals(recipe[i]))found=true;
    float y=210+i*26;
    if(!found&&i==model.collected.size()){noStroke();fill(GOLD,185);rect(35,y-13,239,28,4);}
    noFill();stroke(INK);strokeWeight(1.3);rect(46,y-7,12,12);
    if(found){stroke(0xff417c4d);strokeWeight(3);line(47,y,51,y+4);line(51,y+4,60,y-7);}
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
void drawCollectionBag(){
  boolean hover=heldItem!=null&&hit(1010,150,243,422);
  panel(1010,150,243,422);title("COLLECT",1131,185,24,INK);
  String bagHint=heldItem==null?"Follow the order on FIND":model.isNextIngredient(heldItem)?"Correct next ingredient":"Drop the highlighted FIND item";
  fittedLabel(bagHint,1131,216,18,220,INK);
  if(hover){noFill();stroke(model.isNextIngredient(heldItem)?GOLD:0xffcf6f67);strokeWeight(5);rect(1012,152,239,418,8);}
  for(int i=0;i<model.collected.size();i++)ingredientArt(model.collected.get(i),1052+(i%3)*76,272+(i/3)*68,45);
  if(model.collected.isEmpty()){containImage(folderImg,1064,331,136,112);label("Your finds go in this bag",1131,480,17,INK);}
  label("Collected for later",1131,538,18,INK);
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
// Keep compatibility with earlier drawing callers; both types now share free placement.
void drawAsideItems(){drawPlacedItems();}
void drawStagedItems(){}
boolean insideTrash(float x,float y){
  // Keep the full-size art within the interior, clear of the FIND and COLLECT panels.
  // Placement uses the paw center so the visible rim is reachable without an inset dead zone.
  // The visible interior is wider than the old ellipse. Full sprite extents are
  // constrained separately, so a drop at an edge remains visible and retrievable.
  return x>=TRASH_LEFT&&x<=TRASH_RIGHT&&y>=TRASH_TOP&&y<=TRASH_BOTTOM;
}
void drawCongrats(){
  drawGame();
  pushStyle();noStroke();fill(255,170);rect(0,0,GAME_WIDTH,GAME_HEIGHT);popStyle();
  victorySign("INGREDIENTS COLLECTED!",phrase("Stage {0} - Level {1}",model.missionIndex+1,1));
  for(int i=0;i<3;i++){pushStyle();if(i>=model.lastStars)tint(100);containImage(starImg,437+i*140,336,120,120);popStyle();}
  victoryButton(model.missionIndex<4?"NEXT TRASH":"NEXT LEVEL",500,475,280,55,model.missionIndex<4||level2Unlocked());
  victoryButton("MAIN MENU",500,562,280,55,true);
  victoryButton("RETRY TRASH",500,632,280,55,true);
  int hat=wardrobe.rewardHats[model.missionIndex],accessory=wardrobe.rewardAccessories[model.missionIndex];
  if(hat>=0&&accessory>=0){
    pushStyle();noStroke();fill(0xffe8dcc7);rect(995,440,275,206,24);popStyle();
    fittedLabel(newReward?"NEW WARDROBE FINDS":"STAGE REWARDS",1100,465,18,285,INK);
    containImage(hats[hat],1005,493,90,85);containImage(accessoryImages[accessory],1110,493,90,85);
    fittedLabel(wardrobeHatNames[hat],1050,598,17,140,INK);fittedLabel(wardrobeAccessoryNames[accessory],1160,622,17,190,INK);
  }
}
void drawTimeUp(){
  trashInterior(155);panel(392,167,496,355);title("TIME'S UP!",640,226,40,INK);
  label("Your paws need another try.",640,286,21,INK);
  label("A fresh search gives you two full minutes.",640,329,16,INK);
  button("RETRY TRASH",474,383,332,48,true);button("TRASH CANS",474,451,332,48,true);
}
void drawPause(){
  noStroke();fill(INK,205);rect(0,0,GAME_WIDTH,GAME_HEIGHT);title("TAKE A PAWS",640,180,42,CREAM);
  pauseTextButton("RESUME",466,252,348,49,true);pauseTextButton("RESTART TRASH",466,321,348,49,true);pauseTextButton("TRASH CANS",466,390,348,49,true);pauseTextButton("MAIN MENU",466,459,348,49,true);
  label("The countdown is paused.",640,548,20,CREAM);
  drawStageSensitivity(450,601);
}
void drawHelp(){
  noStroke();fill(INK,210);rect(0,0,GAME_WIDTH,GAME_HEIGHT);panel(232,102,816,516);
  String[] headings={"Follow the recipe","Pick up the top item","Sort what you find","Finish the search"};
  String[] first={"Read FIND from top to bottom. The highlighted row is the item you need next.","Drag either paw to the pile. Only the top item can be lifted.","Drop the next FIND item in COLLECT. Set later ingredients beside the pile.","Pick up set-aside ingredients when they become NEXT. Finish before the timer ends."};
  String[] second={"The timer pauses while this guide is open.","You can release your paw, then drag it again.","Junk stays inside the can. It cannot go in COLLECT.","Pause or restart this trash can at any time."};
  PImage[] pictures={paperImg,leftHandImg,trashIcon,starImg};
  title(headings[helpPage],640,158,30,INK);
  containImage(pictures[helpPage],282,240,190,224);
  wrappedLabel(first[helpPage],510,236,490,23,30,INK);
  float secondY=max(370,248+wrappedLines(first[helpPage],23,490).size()*30);
  wrappedLabel(second[helpPage],510,secondY,490,20,27,INK);
  fittedLabel((helpPage+1)+" / 4",640,514,19,160,INK);
  button("BACK",269,545,180,46,helpPage>0);
  button(helpPage==3?"CLOSE":"NEXT",831,545,180,46,true);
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
  else if(screen==PAPERS||screen==BRIEFING){
    for(int i=0;i<2;i++)if(hit(303+i*367,157,307,390)){paperRead[i]=true;playUiSound();return;}
    if(paperRead[0]&&paperRead[1]&&hit(462,588,356,51)){model.beginSearch();lastTick=millis();screen=GAME;resetPaws();}
  }else if(screen==GAME)gameMousePressed();
  else if(screen==CONGRATS){if(hit(500,475,280,55)){if(model.missionIndex<4)beginMission(model.missionIndex+1);else if(level2Unlocked())startEndingMovie(1);}else if(hit(500,562,280,55))goMenu();else if(hit(500,632,280,55))beginMission(model.missionIndex);}
  else if(screen==TIME_UP){if(hit(474,383,332,48))beginMission(model.missionIndex);else if(hit(474,451,332,48))screen=LEVEL_SELECT;}
}
boolean pawHit(int i){float x=holdingPaw==i&&heldItem!=null?heldPawX():pawX[i],y=holdingPaw==i&&heldItem!=null?heldPawY():pawY[i];float reach=.75+.25*sensitivity,dx=(mouseX-x)/(64*reach),dy=(mouseY-y)/(59*reach);return dx*dx+dy*dy<=1;}
void gameMousePressed(){
  if(hit(180,163,80,31)){checklistExpanded=true;activePaw=-1;return;}
  if(hit(1152,25,43,38)){activePaw=-1;helpPage=0;showHelp=true;return;}if(hit(1205,25,43,38)){activePaw=-1;paused=true;return;}
  // A held object belongs to its paw until deposited; the other paw cannot steal it.
  for(int i=1;i>=0;i--)if(pawHit(i)&&(holdingPaw<0||holdingPaw==i)){
    if(holdingPaw==i)settleHeldPaw();
    activePaw=i;pawOffsetX=pawX[i]-mouseX;pawOffsetY=pawY[i]-mouseY;return;
  }
  if(hit(520,266,240,231))notifyPlayer("Use your paw to grab the top item of the stack.");
}
void movePaw(){
  if(activePaw<0)return;
  pawX[activePaw]=constrain(mouseX+pawOffsetX,45,1230);pawY[activePaw]=constrain(mouseY+pawOffsetY,132,634);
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
  if(x>=1010&&x<=1253&&y>=150&&y<=590){
    if(!heldItem.required)model.feedback="Leave that in the can. Set it beside the pile.";
    else accepted=model.isStaged(heldItem)?model.collectStaged(heldItem):model.collectTop(heldItem);
    if(accepted){placedOrder.remove(heldItem);burst(x,y,28,GOLD);}
  }else if(insideTrash(x,y)&&heldTravelled){
    accepted=model.isStaged(heldItem)||model.aside.contains(heldItem)||model.setAsideTop(heldItem);
    if(accepted){
      int slot=heldItem.id-model.missionIndex*100;
      stagedX[slot]=ingredientPlaceX(heldItem,x+heldOffsetX);stagedY[slot]=ingredientPlaceY(heldItem,y+heldOffsetY);
      placedOrder.remove(heldItem);placedOrder.add(heldItem);
      model.feedback=heldItem.required?"Ingredient set aside. Follow FIND in order.":"Junk stays inside the can.";
      burst(x,y,10,MUTED);
    }
  }else {settleHeldPaw();if(heldTravelled)notifyPlayer("Drop inside the can or on COLLECT.");return;}
  notifyPlayer(model.feedback);
  if(accepted){heldItem=null;holdingPaw=-1;playUiSound();}else settleHeldPaw();
  if(model.missionComplete()){grantMissionReward();playMeow();resetPaws();screen=CONGRATS;toastUntil=0;saveProgress();}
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
    if((screen==COOK_TIMEOUT||screen==COOK_SUCCESS||screen==COOK_GAME&&kitchenPaused)&&(key=='r'||key=='R')){startCooking(cooking.dish);return;}
    if(key==ESC){key=0;if(screen==COOK_GAME){if(kitchenStorage>=0||kitchenNote||kitchenStove){kitchenStorage=-1;kitchenNote=false;kitchenStove=false;return;}kitchenPaused=!kitchenPaused;kitchenHeld="";lastTick=millis();}else if(screen==ENDING_MOVIE)finishEndingMovie();else if(screen==COOK_TUTORIAL)finishKitchenTutorial();else if(screen==COOK_LOADING)openCookingSelection();else if(screen==COOK_SELECT||screen==LEVEL3_ENTRY)openWorldSelection();else goMenu();return;}
    if(screen==ENDING_MOVIE&&(key==' '||key==ENTER)){finishEndingMovie();return;}
    if(screen==COOK_GAME&&key==CODED&&keyCode==java.awt.event.KeyEvent.VK_F3){fifoDebug=!fifoDebug;return;}
    if(screen==COOK_GAME&&(key=='h'||key=='H'||key=='?')){clearKitchenInput();tutorialPage=0;tutorialPractice=false;tutorialReplay=true;screen=COOK_TUTORIAL;return;}
    return;
  }
  if(screen==GAME&&paused&&stageSensitivityKey())return;
  if((screen==TIME_UP||screen==CONGRATS||screen==GAME&&paused)&&(key=='r'||key=='R')){beginMission(model.missionIndex);return;}
  if(key==ESC){key=0;if(showHelp)showHelp=false;else if(screen==GAME){paused=!paused;activePaw=-1;}else if(screen==CUTSCENE)finishCutscene();else if(screen==LEVEL_SELECT)openWorldSelection();else if(screen==LOADING||screen==FOLDER||screen==OPEN_FOLDER||screen==PAPERS||screen==BRIEFING){resetPaws();screen=LEVEL_SELECT;}else goMenu();return;}
  if(screen==CUTSCENE&&(key==' '||key==ENTER))finishCutscene();
  if(screen==GAME&&!paused&&(key=='?'||key=='h'||key=='H')){showHelp=true;helpPage=0;activePaw=-1;}
}
